;; title: ExecDAO
;; version: 1.0.0
;; summary: Executive appointment protocol with time-locked execution and stakeholder delegation
;; description: A DAO contract for managing C-suite executive appointments with time-locked execution,
;;              stakeholder voting, and delegation capabilities for critical corporate decisions.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-timelock-active (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-proposal-not-passed (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-insufficient-votes (err u108))
(define-constant err-invalid-position (err u109))
(define-constant err-already-delegated (err u110))

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var min-voting-power uint u100) ;; Minimum voting power required to create proposal
(define-data-var voting-period uint u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-data-var timelock-period uint u144) ;; ~1 day in blocks
(define-data-var quorum-threshold uint u30) ;; 30% quorum required

;; Executive positions
(define-constant POSITION-CEO u1)
(define-constant POSITION-CFO u2)
(define-constant POSITION-CTO u3)
(define-constant POSITION-COO u4)
(define-constant POSITION-CMO u5)

;; Data Maps

;; Stakeholder voting power
(define-map stakeholders principal uint)

;; Delegation mapping (delegator -> delegate)
(define-map delegations principal principal)

;; Current executives
(define-map executives uint principal)

;; Proposals
(define-map proposals
    uint
    {
        proposer: principal,
        nominee: principal,
        position: uint,
        created-at: uint,
        voting-ends-at: uint,
        execution-available-at: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        title: (string-ascii 100),
        description: (string-ascii 500)
    }
)

;; Voting records (proposal-id -> voter -> voted)
(define-map votes { proposal-id: uint, voter: principal } bool)

;; Private Functions

(define-private (is-valid-position (position uint))
    (or
        (is-eq position POSITION-CEO)
        (or (is-eq position POSITION-CFO)
        (or (is-eq position POSITION-CTO)
        (or (is-eq position POSITION-COO)
            (is-eq position POSITION-CMO)))))
)

(define-private (get-effective-voter (voter principal))
    (match (map-get? delegations voter)
        delegate delegate
        voter
    )
)

(define-private (get-voting-power (voter principal))
    (default-to u0 (map-get? stakeholders voter))
)

(define-private (calculate-total-voting-power)
    ;; In a real implementation, this would sum all stakeholder voting power
    ;; For simplicity, we'll use a fixed total
    u1000
)

(define-private (has-quorum (votes-for uint) (votes-against uint))
    (let
        (
            (total-votes (+ votes-for votes-against))
            (total-power (calculate-total-voting-power))
            (participation-percentage (/ (* total-votes u100) total-power))
        )
        (>= participation-percentage (var-get quorum-threshold))
    )
)

;; Read-Only Functions

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-stakeholder-power (stakeholder principal))
    (get-voting-power stakeholder)
)

(define-read-only (get-executive (position uint))
    (map-get? executives position)
)

(define-read-only (get-delegation (delegator principal))
    (map-get? delegations delegator)
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
    (default-to false (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-voting-period)
    (var-get voting-period)
)

(define-read-only (get-timelock-period)
    (var-get timelock-period)
)

(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            voting-ends-at: (get voting-ends-at proposal),
            execution-available-at: (get execution-available-at proposal),
            executed: (get executed proposal),
            passed: (> (get votes-for proposal) (get votes-against proposal)),
            quorum-met: (has-quorum (get votes-for proposal) (get votes-against proposal))
        })
        err-not-found
    )
)

;; Public Functions

;; Initialize or update stakeholder voting power (owner only)
(define-public (set-stakeholder-power (stakeholder principal) (power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set stakeholders stakeholder power))
    )
)

;; Delegate voting power to another stakeholder
(define-public (delegate-voting-power (delegate principal))
    (let
        (
            (delegator tx-sender)
        )
        (asserts! (> (get-voting-power delegator) u0) err-unauthorized)
        (ok (map-set delegations delegator delegate))
    )
)

;; Remove delegation
(define-public (revoke-delegation)
    (ok (map-delete delegations tx-sender))
)

;; Create a new executive appointment proposal
(define-public (propose-appointment
    (nominee principal)
    (position uint)
    (title (string-ascii 100))
    (description (string-ascii 500)))
    (let
        (
            (proposer tx-sender)
            (proposer-power (get-voting-power proposer))
            (proposal-id (var-get proposal-nonce))
        )
        (asserts! (>= proposer-power (var-get min-voting-power)) err-insufficient-votes)
        (asserts! (is-valid-position position) err-invalid-position)

        (map-set proposals proposal-id {
            proposer: proposer,
            nominee: nominee,
            position: position,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height (var-get voting-period)),
            execution-available-at: (+ stacks-block-height (var-get voting-period) (var-get timelock-period)),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            title: title,
            description: description
        })

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (voter tx-sender)
            (effective-voter (get-effective-voter voter))
            (voting-power (get-voting-power effective-voter))
        )
        (match (map-get? proposals proposal-id)
            proposal
            (let
                (
                    (voting-ends (get voting-ends-at proposal))
                )
                (asserts! (> voting-power u0) err-unauthorized)
                (asserts! (< stacks-block-height voting-ends) err-proposal-expired)
                (asserts! (not (has-voted proposal-id effective-voter)) err-already-voted)

                (map-set votes { proposal-id: proposal-id, voter: effective-voter } true)

                (if support
                    (map-set proposals proposal-id
                        (merge proposal { votes-for: (+ (get votes-for proposal) voting-power) }))
                    (map-set proposals proposal-id
                        (merge proposal { votes-against: (+ (get votes-against proposal) voting-power) }))
                )
                (ok true)
            )
            err-not-found
        )
    )
)

;; Execute a passed proposal after timelock
(define-public (execute-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (votes-for (get votes-for proposal))
                (votes-against (get votes-against proposal))
                (execution-available (get execution-available-at proposal))
                (executed (get executed proposal))
                (nominee (get nominee proposal))
                (position (get position proposal))
            )
            (asserts! (not executed) err-already-executed)
            (asserts! (>= stacks-block-height execution-available) err-timelock-active)
            (asserts! (> votes-for votes-against) err-proposal-not-passed)
            (asserts! (has-quorum votes-for votes-against) err-insufficient-votes)

            ;; Appoint the executive
            (map-set executives position nominee)

            ;; Mark proposal as executed
            (map-set proposals proposal-id (merge proposal { executed: true }))

            (ok true)
        )
        err-not-found
    )
)

;; Admin function to update voting period (owner only)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set voting-period new-period))
    )
)

;; Admin function to update timelock period (owner only)
(define-public (set-timelock-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set timelock-period new-period))
    )
)

;; Admin function to update quorum threshold (owner only)
(define-public (set-quorum-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-unauthorized)
        (ok (var-set quorum-threshold new-threshold))
    )
)
