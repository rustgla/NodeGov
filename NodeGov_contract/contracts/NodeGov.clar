;; title: NodeGov
;; version: 1.0.0
;; summary: Consensus layer governance for node operator accountability
;; description: A governance system that tracks node operator performance,
;;              enables community oversight, and enforces accountability through
;;              reputation scoring, slashing mechanisms, and decentralized voting.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NODE-NOT-FOUND (err u101))
(define-constant ERR-NODE-ALREADY-REGISTERED (err u102))
(define-constant ERR-INSUFFICIENT-STAKE (err u103))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u104))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-NODE-SUSPENDED (err u108))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u109))

;; Minimum stake required to register as a node operator (in microstacks)
(define-constant MIN-STAKE u1000000)

;; Reputation thresholds
(define-constant MIN-REPUTATION u50)
(define-constant STARTING-REPUTATION u100)
(define-constant MAX-REPUTATION u200)

;; Voting parameters
(define-constant VOTING-PERIOD u1440) ;; blocks (~10 days)
(define-constant QUORUM-PERCENTAGE u30) ;; 30% of total stake

;; data vars
;;
(define-data-var total-nodes uint u0)
(define-data-var total-stake uint u0)
(define-data-var proposal-nonce uint u0)

;; data maps
;;

;; Node operator registry
(define-map node-operators
    principal
    {
        stake: uint,
        reputation: uint,
        uptime-score: uint,
        registration-height: uint,
        last-activity: uint,
        is-active: bool,
        is-suspended: bool,
        total-violations: uint
    }
)

;; Node performance metrics
(define-map node-metrics
    principal
    {
        blocks-validated: uint,
        blocks-missed: uint,
        consensus-votes: uint,
        slashing-events: uint,
        rewards-earned: uint
    }
)

;; Governance proposals
(define-map proposals
    uint
    {
        proposer: principal,
        proposal-type: (string-ascii 20),
        target-node: (optional principal),
        description: (string-utf8 256),
        votes-for: uint,
        votes-against: uint,
        start-height: uint,
        end-height: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes for each proposal
(define-map proposal-votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Reputation events log
(define-map reputation-events
    { node: principal, event-id: uint }
    {
        event-type: (string-ascii 20),
        reputation-change: int,
        block-height: uint,
        reason: (string-utf8 128)
    }
)

;; public functions
;;

;; Register as a node operator
(define-public (register-node (stake-amount uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Validate stake amount
        (asserts! (>= stake-amount MIN-STAKE) ERR-INSUFFICIENT-STAKE)

        ;; Check if node is not already registered
        (asserts! (is-none (map-get? node-operators caller)) ERR-NODE-ALREADY-REGISTERED)

        ;; Register the node
        (map-set node-operators caller
            {
                stake: stake-amount,
                reputation: STARTING-REPUTATION,
                uptime-score: u100,
                registration-height: stacks-block-height,
                last-activity: stacks-block-height,
                is-active: true,
                is-suspended: false,
                total-violations: u0
            }
        )

        ;; Initialize metrics
        (map-set node-metrics caller
            {
                blocks-validated: u0,
                blocks-missed: u0,
                consensus-votes: u0,
                slashing-events: u0,
                rewards-earned: u0
            }
        )

        ;; Update total counters
        (var-set total-nodes (+ (var-get total-nodes) u1))
        (var-set total-stake (+ (var-get total-stake) stake-amount))

        (ok true)
    )
)

;; Increase stake for existing node
(define-public (increase-stake (additional-stake uint))
    (let
        (
            (caller tx-sender)
            (node-data (unwrap! (map-get? node-operators caller) ERR-NODE-NOT-FOUND))
        )
        (asserts! (> additional-stake u0) ERR-INVALID-PARAMETERS)

        ;; Update node stake
        (map-set node-operators caller
            (merge node-data { stake: (+ (get stake node-data) additional-stake) })
        )

        ;; Update total stake
        (var-set total-stake (+ (var-get total-stake) additional-stake))

        (ok true)
    )
)

;; Report block validation (called by consensus mechanism)
(define-public (report-block-validation (node principal) (validated bool))
    (let
        (
            (node-data (unwrap! (map-get? node-operators node) ERR-NODE-NOT-FOUND))
            (metrics (unwrap! (map-get? node-metrics node) ERR-NODE-NOT-FOUND))
        )
        ;; Update metrics
        (if validated
            (map-set node-metrics node
                (merge metrics { blocks-validated: (+ (get blocks-validated metrics) u1) })
            )
            (map-set node-metrics node
                (merge metrics { blocks-missed: (+ (get blocks-missed metrics) u1) })
            )
        )

        ;; Update last activity
        (map-set node-operators node
            (merge node-data { last-activity: stacks-block-height })
        )

        ;; Adjust reputation if block was missed
        (if (not validated)
            (adjust-reputation node (- 5) u"Missed block validation")
            (ok true)
        )
    )
)

;; Submit a governance proposal
(define-public (submit-proposal
    (proposal-type (string-ascii 20))
    (target-node (optional principal))
    (description (string-utf8 256)))
    (let
        (
            (caller tx-sender)
            (node-data (unwrap! (map-get? node-operators caller) ERR-NOT-AUTHORIZED))
            (proposal-id (var-get proposal-nonce))
        )
        ;; Ensure proposer has minimum reputation
        (asserts! (>= (get reputation node-data) MIN-REPUTATION) ERR-INSUFFICIENT-REPUTATION)

        ;; Create proposal
        (map-set proposals proposal-id
            {
                proposer: caller,
                proposal-type: proposal-type,
                target-node: target-node,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-height: stacks-block-height,
                end-height: (+ stacks-block-height VOTING-PERIOD),
                executed: false,
                passed: false
            }
        )

        ;; Increment proposal nonce
        (var-set proposal-nonce (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (node-data (unwrap! (map-get? node-operators caller) ERR-NOT-AUTHORIZED))
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (vote-weight (get stake node-data))
        )
        ;; Ensure node is active and not suspended
        (asserts! (get is-active node-data) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-suspended node-data)) ERR-NODE-SUSPENDED)

        ;; Ensure voting is still open
        (asserts! (< stacks-block-height (get end-height proposal)) ERR-VOTING-CLOSED)

        ;; Ensure hasn't voted already
        (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: caller }))
            ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set proposal-votes
            { proposal-id: proposal-id, voter: caller }
            { vote: vote-for, weight: vote-weight }
        )

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal { votes-for: (+ (get votes-for proposal) vote-weight) })
            )
            (map-set proposals proposal-id
                (merge proposal { votes-against: (+ (get votes-against proposal) vote-weight) })
            )
        )

        ;; Update node metrics
        (let
            (
                (metrics (unwrap! (map-get? node-metrics caller) ERR-NODE-NOT-FOUND))
            )
            (map-set node-metrics caller
                (merge metrics { consensus-votes: (+ (get consensus-votes metrics) u1) })
            )
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (quorum-needed (/ (* (var-get total-stake) QUORUM-PERCENTAGE) u100))
        )
        ;; Ensure voting period has ended
        (asserts! (>= stacks-block-height (get end-height proposal)) ERR-VOTING-CLOSED)

        ;; Ensure not already executed
        (asserts! (not (get executed proposal)) ERR-INVALID-PARAMETERS)

        ;; Check if quorum reached and proposal passed
        (let
            (
                (passed (and
                    (>= total-votes quorum-needed)
                    (> (get votes-for proposal) (get votes-against proposal))
                ))
            )
            ;; Mark as executed
            (map-set proposals proposal-id
                (merge proposal { executed: true, passed: passed })
            )

            ;; Execute action if passed
            (if (and passed (is-some (get target-node proposal)))
                (execute-proposal-action
                    (get proposal-type proposal)
                    (unwrap-panic (get target-node proposal))
                )
                (ok passed)
            )
        )
    )
)

;; Slash a node for violations (requires governance approval)
(define-public (slash-node (node principal) (slash-percentage uint))
    (let
        (
            (node-data (unwrap! (map-get? node-operators node) ERR-NODE-NOT-FOUND))
            (metrics (unwrap! (map-get? node-metrics node) ERR-NODE-NOT-FOUND))
            (slash-amount (/ (* (get stake node-data) slash-percentage) u100))
        )
        ;; Only contract owner or governance can slash
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        ;; Ensure valid slash percentage
        (asserts! (<= slash-percentage u100) ERR-INVALID-PARAMETERS)

        ;; Update node stake and metrics
        (map-set node-operators node
            (merge node-data
                {
                    stake: (- (get stake node-data) slash-amount),
                    total-violations: (+ (get total-violations node-data) u1)
                }
            )
        )

        (map-set node-metrics node
            (merge metrics { slashing-events: (+ (get slashing-events metrics) u1) })
        )

        ;; Reduce total stake
        (var-set total-stake (- (var-get total-stake) slash-amount))

        ;; Adjust reputation
        (adjust-reputation node (- 20) u"Slashing event")
    )
)

;; Suspend a node operator
(define-public (suspend-node (node principal))
    (let
        (
            (node-data (unwrap! (map-get? node-operators node) ERR-NODE-NOT-FOUND))
        )
        ;; Only contract owner or governance can suspend
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set node-operators node
            (merge node-data { is-suspended: true, is-active: false })
        )

        (ok true)
    )
)

;; Reinstate a suspended node
(define-public (reinstate-node (node principal))
    (let
        (
            (node-data (unwrap! (map-get? node-operators node) ERR-NODE-NOT-FOUND))
        )
        ;; Only contract owner or governance can reinstate
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (get is-suspended node-data) ERR-INVALID-PARAMETERS)

        (map-set node-operators node
            (merge node-data { is-suspended: false, is-active: true })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get node operator information
(define-read-only (get-node-info (node principal))
    (map-get? node-operators node)
)

;; Get node metrics
(define-read-only (get-node-metrics (node principal))
    (map-get? node-metrics node)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Check if address has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get total number of registered nodes
(define-read-only (get-total-nodes)
    (ok (var-get total-nodes))
)

;; Get total stake across all nodes
(define-read-only (get-total-stake)
    (ok (var-get total-stake))
)

;; Calculate node's voting power (stake weighted by reputation)
(define-read-only (get-voting-power (node principal))
    (match (map-get? node-operators node)
        node-data
            (ok (/ (* (get stake node-data) (get reputation node-data)) u100))
        ERR-NODE-NOT-FOUND
    )
)

;; Get node uptime percentage
(define-read-only (get-uptime-percentage (node principal))
    (match (map-get? node-metrics node)
        metrics
            (let
                (
                    (total-validations (+ (get blocks-validated metrics) (get blocks-missed metrics)))
                )
                (if (> total-validations u0)
                    (ok (/ (* (get blocks-validated metrics) u100) total-validations))
                    (ok u100)
                )
            )
        ERR-NODE-NOT-FOUND
    )
)

;; Check if node is in good standing
(define-read-only (is-node-in-good-standing (node principal))
    (match (map-get? node-operators node)
        node-data
            (ok (and
                (get is-active node-data)
                (not (get is-suspended node-data))
                (>= (get reputation node-data) MIN-REPUTATION)
                (>= (get stake node-data) MIN-STAKE)
            ))
        ERR-NODE-NOT-FOUND
    )
)

;; private functions
;;

;; Adjust node reputation
(define-private (adjust-reputation (node principal) (change int) (reason (string-utf8 128)))
    (match (map-get? node-operators node)
        node-data
            (let
                (
                    (current-rep (get reputation node-data))
                    (new-rep
                        (if (< change 0)
                            ;; Decreasing reputation
                            (if (> (to-uint (- change)) current-rep)
                                u0
                                (- current-rep (to-uint (- change)))
                            )
                            ;; Increasing reputation
                            (let
                                (
                                    (increased (+ current-rep (to-uint change)))
                                )
                                (if (> increased MAX-REPUTATION)
                                    MAX-REPUTATION
                                    increased
                                )
                            )
                        )
                    )
                )
                (map-set node-operators node
                    (merge node-data { reputation: new-rep })
                )
                (ok true)
            )
        ERR-NODE-NOT-FOUND
    )
)

;; Execute proposal action based on type
(define-private (execute-proposal-action (action-type (string-ascii 20)) (target principal))
    (if (is-eq action-type "suspend")
        (suspend-node target)
        (if (is-eq action-type "slash")
            (slash-node target u10) ;; Default 10% slash
            (ok true) ;; Unknown action type, just mark as executed
        )
    )
)
