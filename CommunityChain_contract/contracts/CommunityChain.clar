;; title: CommunityChain
;; version: 1.0.0
;; summary: Residential collective coordination system for community bylaws and association decisions
;; description: Features weighted resident voting and escrow-secured execution of ratified modifications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-voting-ended (err u104))
(define-constant err-voting-active (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-insufficient-quorum (err u107))
(define-constant err-proposal-not-approved (err u108))
(define-constant err-already-executed (err u109))
(define-constant err-insufficient-funds (err u110))
(define-constant err-invalid-weight (err u111))

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var quorum-percentage uint u50) ;; 50% quorum requirement
(define-data-var approval-threshold uint u66) ;; 66% approval threshold

;; Data Maps

;; Resident registry with voting weight
(define-map residents
    principal
    {
        weight: uint,
        registered-at: uint,
        active: bool
    }
)

;; Proposals for community decisions
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        created-at: uint,
        voting-end-block: uint,
        executed: bool,
        execution-amount: uint, ;; STX amount for escrow if applicable
        votes-for: uint,
        votes-against: uint,
        total-weight-voted: uint
    }
)

;; Track votes per proposal per resident
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        weight: uint,
        support: bool,
        voted-at: uint
    }
)

;; Escrow funds for proposals
(define-map proposal-escrow
    uint
    uint ;; amount in STX
)

;; Read-Only Functions

(define-read-only (get-resident (resident principal))
    (map-get? residents resident)
)

(define-read-only (is-registered (resident principal))
    (match (map-get? residents resident)
        resident-data (get active resident-data)
        false
    )
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-proposal-escrow (proposal-id uint))
    (default-to u0 (map-get? proposal-escrow proposal-id))
)

(define-read-only (get-quorum-percentage)
    (var-get quorum-percentage)
)

(define-read-only (get-approval-threshold)
    (var-get approval-threshold)
)

(define-read-only (get-current-proposal-nonce)
    (var-get proposal-nonce)
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Note: Voting status is checked dynamically in cast-vote function
;; Cannot use block-height in read-only functions in Clarity 3

(define-read-only (calculate-total-weight)
    ;; This is a simplified version - in production you'd iterate through all residents
    ;; For now returns a placeholder
    u1000
)

;; Public Functions

;; Register a new resident with voting weight
(define-public (register-resident (resident principal) (weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> weight u0) err-invalid-weight)
        (asserts! (is-none (map-get? residents resident)) err-already-registered)
        (ok (map-set residents resident {
            weight: weight,
            registered-at: stacks-block-height,
            active: true
        }))
    )
)

;; Update resident voting weight
(define-public (update-resident-weight (resident principal) (new-weight uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-weight u0) err-invalid-weight)
        (match (map-get? residents resident)
            resident-data
                (ok (map-set residents resident
                    (merge resident-data {weight: new-weight})
                ))
            err-not-registered
        )
    )
)

;; Deactivate a resident
(define-public (deactivate-resident (resident principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? residents resident)
            resident-data
                (ok (map-set residents resident
                    (merge resident-data {active: false})
                ))
            err-not-registered
        )
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (voting-duration uint)
    (execution-amount uint))
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (resident-data (unwrap! (map-get? residents tx-sender) err-not-registered))
        )
        (asserts! (get active resident-data) err-not-registered)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            created-at: stacks-block-height,
            voting-end-block: (+ stacks-block-height voting-duration),
            executed: false,
            execution-amount: execution-amount,
            votes-for: u0,
            votes-against: u0,
            total-weight-voted: u0
        })
        (if (> execution-amount u0)
            (map-set proposal-escrow proposal-id u0)
            true
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (resident-data (unwrap! (map-get? residents tx-sender) err-not-registered))
            (voter-weight (get weight resident-data))
        )
        (asserts! (get active resident-data) err-not-registered)
        (asserts! (< stacks-block-height (get voting-end-block proposal)) err-voting-ended)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) err-already-voted)

        ;; Record the vote
        (map-set votes
            {proposal-id: proposal-id, voter: tx-sender}
            {
                weight: voter-weight,
                support: support,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if support
                    (+ (get votes-for proposal) voter-weight)
                    (get votes-for proposal)
                ),
                votes-against: (if support
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voter-weight)
                ),
                total-weight-voted: (+ (get total-weight-voted proposal) voter-weight)
            })
        )
        (ok true)
    )
)

;; Fund proposal escrow (for proposals requiring financial backing)
(define-public (fund-proposal-escrow (proposal-id uint) (amount uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (current-escrow (get-proposal-escrow proposal-id))
        )
        (asserts! (> amount u0) err-insufficient-funds)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set proposal-escrow proposal-id (+ current-escrow amount))
        (ok true)
    )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-weight (calculate-total-weight))
            (quorum-required (* total-weight (var-get quorum-percentage)))
            (total-votes-weight (* (get total-weight-voted proposal) u100))
        )
        (asserts! (>= stacks-block-height (get voting-end-block proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-already-executed)

        ;; Check quorum
        (asserts! (>= total-votes-weight quorum-required) err-insufficient-quorum)

        ;; Check approval threshold
        (let
            (
                (approval-percentage (if (> (get total-weight-voted proposal) u0)
                    (/ (* (get votes-for proposal) u100) (get total-weight-voted proposal))
                    u0
                ))
            )
            (asserts! (>= approval-percentage (var-get approval-threshold)) err-proposal-not-approved)

            ;; Mark as executed
            (map-set proposals proposal-id (merge proposal {executed: true}))

            ;; If there's escrow, transfer to proposer
            (let
                (
                    (escrow-amount (get-proposal-escrow proposal-id))
                )
                (if (> escrow-amount u0)
                    (try! (as-contract (stx-transfer? escrow-amount tx-sender (get proposer proposal))))
                    true
                )
            )
            (ok true)
        )
    )
)

;; Admin function to update quorum percentage
(define-public (set-quorum-percentage (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-percentage u100) err-invalid-weight)
        (ok (var-set quorum-percentage new-percentage))
    )
)

;; Admin function to update approval threshold
(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-weight)
        (ok (var-set approval-threshold new-threshold))
    )
)
