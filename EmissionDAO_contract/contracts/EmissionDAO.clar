;; title: EmissionDAO
;; version: 1.0.0
;; summary: Atmospheric policy voting platform for emission reduction strategies
;; description: A DAO for voting on emission reduction strategies and ecological action
;; prioritization using oracle-fed carbon data and participatory governance

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-invalid-oracle (err u106))
(define-constant err-invalid-threshold (err u107))
(define-constant err-insufficient-voting-power (err u108))

;; Voting and proposal parameters
(define-constant min-proposal-duration u144) ;; ~1 day in blocks
(define-constant max-proposal-duration u4320) ;; ~30 days in blocks
(define-constant quorum-threshold u1000) ;; Minimum total votes needed (adjustable)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var oracle-address (optional principal) none)
(define-data-var carbon-data uint u0) ;; Latest carbon emission data from oracle
(define-data-var last-oracle-update uint u0)
(define-data-var governance-token-supply uint u0)

;; data maps

;; Member registry with voting power
(define-map members
  principal
  {
    voting-power: uint,
    joined-at: uint,
    is-active: bool
  }
)

;; Proposals for emission reduction strategies
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-emission-reduction: uint, ;; Target reduction in percentage (e.g., 20 = 20%)
    action-type: (string-ascii 50), ;; e.g., "reforestation", "renewable-energy", "carbon-tax"
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    status: (string-ascii 20) ;; "active", "passed", "rejected", "executed"
  }
)

;; Track votes by member for each proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-for: bool,
    voting-power: uint,
    voted-at: uint
  }
)

;; Authorized oracle addresses
(define-map authorized-oracles principal bool)

;; Carbon emission data history
(define-map carbon-history
  uint ;; block height
  {
    emission-level: uint,
    updated-by: principal,
    timestamp: uint
  }
)

;; public functions

;; Initialize the DAO with founding members
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (register-member tx-sender u1000))
    (ok true)
  )
)

;; Register a new member with voting power
(define-public (register-member (member principal) (voting-power uint))
  (begin
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-some (map-get? members tx-sender)))
              err-not-authorized)
    (asserts! (> voting-power u0) err-insufficient-voting-power)

    (map-set members member {
      voting-power: voting-power,
      joined-at: stacks-block-height,
      is-active: true
    })

    (var-set governance-token-supply
      (+ (var-get governance-token-supply) voting-power))

    (ok true)
  )
)

;; Update member voting power
(define-public (update-voting-power (member principal) (new-power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((member-data (unwrap! (map-get? members member) err-not-authorized)))
      (let ((old-power (get voting-power member-data)))
        (map-set members member
          (merge member-data { voting-power: new-power }))

        ;; Update total supply
        (var-set governance-token-supply
          (+ (- (var-get governance-token-supply) old-power) new-power))

        (ok true)
      )
    )
  )
)

;; Create a new proposal for emission reduction
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (target-reduction uint)
  (action-type (string-ascii 50))
  (duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (member-data (unwrap! (map-get? members tx-sender) err-not-authorized))
    )

    ;; Validate proposer is active member
    (asserts! (get is-active member-data) err-not-authorized)

    ;; Validate duration
    (asserts! (and (>= duration min-proposal-duration)
                   (<= duration max-proposal-duration))
              err-invalid-threshold)

    ;; Create proposal
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      target-emission-reduction: target-reduction,
      action-type: action-type,
      votes-for: u0,
      votes-against: u0,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height duration),
      executed: false,
      status: "active"
    })

    ;; Increment counter
    (var-set proposal-counter proposal-id)

    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-authorized))
      (member-power (get voting-power member-data))
    )

    ;; Validate member is active
    (asserts! (get is-active member-data) err-not-authorized)

    ;; Validate proposal is active
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)

    ;; Check if proposal has expired
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)

    ;; Check if already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
              err-already-voted)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote-for: vote-for,
        voting-power: member-power,
        voted-at: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) member-power) }))
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) member-power) }))
    )

    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
    )

    ;; Check proposal has ended
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-active)

    ;; Check not already finalized
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)

    ;; Determine outcome based on quorum and majority
    (let
      (
        (quorum-met (>= total-votes quorum-threshold))
        (passed (and quorum-met (> votes-for votes-against)))
      )

      (map-set proposals proposal-id
        (merge proposal {
          status: (if passed "passed" "rejected")
        })
      )

      (ok passed)
    )
  )
)

;; Execute a passed proposal (placeholder for actual execution logic)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )

    ;; Validate proposal has passed
    (asserts! (is-eq (get status proposal) "passed") err-proposal-not-active)

    ;; Validate not already executed
    (asserts! (not (get executed proposal)) err-proposal-not-active)

    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal {
        executed: true,
        status: "executed"
      })
    )

    ;; Actual execution logic would go here
    ;; (e.g., fund allocation, policy implementation triggers)

    (ok true)
  )
)

;; Oracle function to update carbon emission data
(define-public (update-carbon-data (emission-level uint))
  (begin
    ;; Only authorized oracles can update
    (asserts! (default-to false (map-get? authorized-oracles tx-sender))
              err-invalid-oracle)

    ;; Update current data
    (var-set carbon-data emission-level)
    (var-set last-oracle-update stacks-block-height)

    ;; Store in history
    (map-set carbon-history stacks-block-height {
      emission-level: emission-level,
      updated-by: tx-sender,
      timestamp: stacks-block-height
    })

    (ok true)
  )
)

;; Authorize an oracle address
(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle true)
    (ok true)
  )
)

;; Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle false)
    (ok true)
  )
)

;; Deactivate a member
(define-public (deactivate-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((member-data (unwrap! (map-get? members member) err-not-authorized)))
      (map-set members member
        (merge member-data { is-active: false }))
      (ok true)
    )
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current carbon data
(define-read-only (get-carbon-data)
  (ok {
    emission-level: (var-get carbon-data),
    last-update: (var-get last-oracle-update)
  })
)

;; Get carbon data history for a specific block
(define-read-only (get-carbon-history (block uint))
  (map-get? carbon-history block)
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

;; Check if an address is an authorized oracle
(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

;; Get total governance token supply
(define-read-only (get-total-voting-power)
  (ok (var-get governance-token-supply))
)

;; Check if a proposal is active and can be voted on
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (and
                   (is-eq (get status proposal) "active")
                   (<= stacks-block-height (get end-block proposal))
                 ))
    (ok false)
  )
)

;; Get proposal voting results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      status: (get status proposal),
      quorum-met: (>= (+ (get votes-for proposal) (get votes-against proposal)) quorum-threshold)
    })
    err-proposal-not-found
  )
)
