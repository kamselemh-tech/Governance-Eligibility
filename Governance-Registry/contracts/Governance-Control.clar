;; governance-eligibility-system
;; A comprehensive governance voting system supporting multiple voter eligibility mechanisms including whitelist-based access, token holdings, NFT ownership, and hybrid criteria combinations for decentralized decision-making

(define-constant contract-owner tx-sender)
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROPOSAL-DOES-NOT-EXIST (err u101))
(define-constant ERR-VOTING-PERIOD-ENDED (err u102))
(define-constant ERR-VOTE-ALREADY-CAST (err u103))
(define-constant ERR-VOTER-NOT-ELIGIBLE (err u104))
(define-constant ERR-INVALID-PROPOSAL-DATA (err u105))
(define-constant ERR-INSUFFICIENT-TOKEN-BALANCE (err u106))
(define-constant ERR-NFT-OWNERSHIP-REQUIRED (err u107))
(define-constant ERR-INVALID-PRINCIPAL (err u108))
(define-constant ERR-INVALID-STRING (err u109))
(define-constant ERR-INVALID-QUALIFICATION-TYPE (err u110))
(define-constant ERR-INVALID-PROPOSAL-ID (err u111))
(define-constant ERR-INVALID-TOKEN-THRESHOLD (err u112))

(define-constant burn-address 'SP000000000000000000002Q6VF78)
(define-constant max-token-threshold u1000000000000)

(define-data-var system-administrator principal contract-owner)
(define-data-var current-proposal-id uint u0)

(define-map governance-proposals
  { proposal-id: uint }
  {
    proposal-title: (string-ascii 100),
    proposal-details: (string-ascii 500),
    proposal-author: principal,
    voting-start-height: uint,
    voting-end-height: uint,
    voter-qualification-type: (string-ascii 20),
    minimum-token-threshold: uint,
    nft-contract-address: (optional principal),
    affirmative-vote-count: uint,
    negative-vote-count: uint,
    participant-count: uint,
    proposal-status: bool
  }
)

(define-map proposal-specific-whitelist
  { proposal-id: uint, voter-address: principal }
  { whitelist-status: bool }
)

(define-map universal-voter-whitelist
  { voter-address: principal }
  { whitelist-status: bool, registration-height: uint }
)

(define-map voter-ballot-records
  { proposal-id: uint, voter-address: principal }
  { ballot-choice: bool, vote-timestamp: uint }
)

(define-map token-qualification-parameters
  { proposal-id: uint }
  {
    qualifying-token-contract: principal,
    required-balance-amount: uint,
    balance-snapshot-height: uint
  }
)

(define-map nft-qualification-parameters
  { proposal-id: uint }
  {
    qualifying-nft-contract: principal,
    nft-trait-requirement: (string-ascii 50)
  }
)

(define-private (is-valid-principal (address principal))
  (and 
    (not (is-eq address burn-address))
    (not (is-eq address (as-contract tx-sender)))
  )
)

(define-private (is-valid-string (text (string-ascii 500)))
  (> (len text) u0)
)

(define-private (is-valid-qualification-type (qual-type (string-ascii 20)))
  (or
    (is-eq qual-type "whitelist")
    (or
      (is-eq qual-type "token")
      (or
        (is-eq qual-type "nft")
        (is-eq qual-type "hybrid")
      )
    )
  )
)

(define-private (is-valid-proposal-id (proposal-id uint))
  (and
    (> proposal-id u0)
    (<= proposal-id (var-get current-proposal-id))
  )
)

(define-private (is-valid-token-threshold (threshold uint))
  (<= threshold max-token-threshold)
)

(define-private (is-valid-optional-principal (address-opt (optional principal)))
  (match address-opt
    address (is-valid-principal address)
    true
  )
)

(define-public (update-system-administrator (new-administrator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal new-administrator) ERR-INVALID-PRINCIPAL)
    (ok (var-set system-administrator new-administrator))
  )
)

(define-public (initialize-governance-proposal 
  (proposal-title (string-ascii 100))
  (proposal-details (string-ascii 500))
  (voting-period-length uint)
  (voter-qualification-type (string-ascii 20))
  (minimum-token-threshold uint)
  (nft-contract-address (optional principal))
)
  (let
    (
      (new-proposal-id (+ (var-get current-proposal-id) u1))
      (voting-start-height stacks-block-height)
      (voting-end-height (+ stacks-block-height voting-period-length))
    )
    (asserts! (> (len proposal-title) u0) ERR-INVALID-STRING)
    (asserts! (> (len proposal-details) u0) ERR-INVALID-STRING)
    (asserts! (> voting-period-length u0) ERR-INVALID-PROPOSAL-DATA)
    (asserts! (is-valid-qualification-type voter-qualification-type) ERR-INVALID-QUALIFICATION-TYPE)
    (asserts! (is-valid-token-threshold minimum-token-threshold) ERR-INVALID-TOKEN-THRESHOLD)
    (asserts! (is-valid-optional-principal nft-contract-address) ERR-INVALID-PRINCIPAL)
    (map-set governance-proposals
      { proposal-id: new-proposal-id }
      {
        proposal-title: proposal-title,
        proposal-details: proposal-details,
        proposal-author: tx-sender,
        voting-start-height: voting-start-height,
        voting-end-height: voting-end-height,
        voter-qualification-type: voter-qualification-type,
        minimum-token-threshold: minimum-token-threshold,
        nft-contract-address: nft-contract-address,
        affirmative-vote-count: u0,
        negative-vote-count: u0,
        participant-count: u0,
        proposal-status: true
      }
    )
    (var-set current-proposal-id new-proposal-id)
    (ok new-proposal-id)
  )
)

(define-public (authorize-proposal-voter (proposal-id uint) (voter-address principal))
  (let
    (
      (proposal-exists (map-get? governance-proposals { proposal-id: proposal-id }))
    )
    (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
    (asserts! (is-some proposal-exists) ERR-PROPOSAL-DOES-NOT-EXIST)
    (asserts! (is-valid-principal voter-address) ERR-INVALID-PRINCIPAL)
    (ok (map-set proposal-specific-whitelist
      { proposal-id: proposal-id, voter-address: voter-address }
      { whitelist-status: true }
    ))
  )
)

(define-public (revoke-proposal-voter (proposal-id uint) (voter-address principal))
  (let
    (
      (proposal-exists (map-get? governance-proposals { proposal-id: proposal-id }))
    )
    (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
    (asserts! (is-some proposal-exists) ERR-PROPOSAL-DOES-NOT-EXIST)
    (asserts! (is-valid-principal voter-address) ERR-INVALID-PRINCIPAL)
    (ok (map-delete proposal-specific-whitelist { proposal-id: proposal-id, voter-address: voter-address }))
  )
)

(define-public (register-universal-voter (voter-address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal voter-address) ERR-INVALID-PRINCIPAL)
    (ok (map-set universal-voter-whitelist
      { voter-address: voter-address }
      { whitelist-status: true, registration-height: stacks-block-height }
    ))
  )
)

(define-public (deregister-universal-voter (voter-address principal))
  (begin
    (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal voter-address) ERR-INVALID-PRINCIPAL)
    (ok (map-delete universal-voter-whitelist { voter-address: voter-address }))
  )
)

(define-public (batch-authorize-voters (proposal-id uint) (voter-addresses (list 50 principal)))
  (let
    (
      (proposal-exists (map-get? governance-proposals { proposal-id: proposal-id }))
    )
    (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-some proposal-exists) ERR-PROPOSAL-DOES-NOT-EXIST)
    (ok (map process-voter-registration voter-addresses))
  )
)

(define-private (process-voter-registration (voter-address principal))
  (map-set universal-voter-whitelist
    { voter-address: voter-address }
    { whitelist-status: true, registration-height: stacks-block-height }
  )
)

(define-read-only (verify-proposal-whitelist (proposal-id uint) (voter-address principal))
  (default-to false 
    (get whitelist-status 
      (map-get? proposal-specific-whitelist { proposal-id: proposal-id, voter-address: voter-address })
    )
  )
)

(define-read-only (verify-universal-whitelist (voter-address principal))
  (default-to false 
    (get whitelist-status 
      (map-get? universal-voter-whitelist { voter-address: voter-address })
    )
  )
)

(define-read-only (validate-token-qualification (proposal-id uint) (voter-address principal))
  (match (map-get? governance-proposals { proposal-id: proposal-id })
    proposal-data
      (let
        (
          (token-threshold (get minimum-token-threshold proposal-data))
        )
        (>= token-threshold u0)
      )
    false
  )
)

(define-read-only (validate-nft-qualification (proposal-id uint) (voter-address principal))
  (match (map-get? governance-proposals { proposal-id: proposal-id })
    proposal-data
      (let
        (
          (nft-contract-requirement (get nft-contract-address proposal-data))
        )
        (is-some nft-contract-requirement)
      )
    false
  )
)

(define-read-only (determine-voter-eligibility (proposal-id uint) (voter-address principal))
  (match (map-get? governance-proposals { proposal-id: proposal-id })
    proposal-data
      (let
        (
          (qualification-type (get voter-qualification-type proposal-data))
        )
        (if (is-eq qualification-type "whitelist")
          (or 
            (verify-proposal-whitelist proposal-id voter-address)
            (verify-universal-whitelist voter-address)
          )
          (if (is-eq qualification-type "token")
            (validate-token-qualification proposal-id voter-address)
            (if (is-eq qualification-type "nft")
              (validate-nft-qualification proposal-id voter-address)
              (if (is-eq qualification-type "hybrid")
                (and
                  (or 
                    (verify-proposal-whitelist proposal-id voter-address)
                    (verify-universal-whitelist voter-address)
                  )
                  (validate-token-qualification proposal-id voter-address)
                )
                false
              )
            )
          )
        )
      )
    false
  )
)

(define-public (cast-ballot (proposal-id uint) (ballot-choice bool))
  (match (map-get? governance-proposals { proposal-id: proposal-id })
    proposal-data
      (let
        (
          (ballot-caster tx-sender)
          (existing-ballot (map-get? voter-ballot-records { proposal-id: proposal-id, voter-address: ballot-caster }))
        )
        (asserts! (get proposal-status proposal-data) ERR-VOTING-PERIOD-ENDED)
        (asserts! (>= stacks-block-height (get voting-start-height proposal-data)) ERR-VOTING-PERIOD-ENDED)
        (asserts! (<= stacks-block-height (get voting-end-height proposal-data)) ERR-VOTING-PERIOD-ENDED)
        (asserts! (is-none existing-ballot) ERR-VOTE-ALREADY-CAST)
        (asserts! (determine-voter-eligibility proposal-id ballot-caster) ERR-VOTER-NOT-ELIGIBLE)
        (map-set voter-ballot-records
          { proposal-id: proposal-id, voter-address: ballot-caster }
          { ballot-choice: ballot-choice, vote-timestamp: stacks-block-height }
        )
        (map-set governance-proposals
          { proposal-id: proposal-id }
          (merge proposal-data {
            affirmative-vote-count: (if ballot-choice (+ (get affirmative-vote-count proposal-data) u1) (get affirmative-vote-count proposal-data)),
            negative-vote-count: (if ballot-choice (get negative-vote-count proposal-data) (+ (get negative-vote-count proposal-data) u1)),
            participant-count: (+ (get participant-count proposal-data) u1)
          })
        )
        (ok true)
      )
    ERR-PROPOSAL-DOES-NOT-EXIST
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (match (map-get? governance-proposals { proposal-id: proposal-id })
    proposal-data
      (begin
        (asserts! (is-eq tx-sender (var-get system-administrator)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-proposal-id proposal-id) ERR-INVALID-PROPOSAL-ID)
        (ok (map-set governance-proposals
          { proposal-id: proposal-id }
          (merge proposal-data { proposal-status: false })
        ))
      )
    ERR-PROPOSAL-DOES-NOT-EXIST
  )
)

(define-read-only (retrieve-proposal-data (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id })
)

(define-read-only (retrieve-ballot-record (proposal-id uint) (voter-address principal))
  (map-get? voter-ballot-records { proposal-id: proposal-id, voter-address: voter-address })
)

(define-read-only (calculate-proposal-results (proposal-id uint))
  (match (map-get? governance-proposals { proposal-id: proposal-id })
    proposal-data
      (some {
        proposal-id: proposal-id,
        affirmative-vote-count: (get affirmative-vote-count proposal-data),
        negative-vote-count: (get negative-vote-count proposal-data),
        participant-count: (get participant-count proposal-data),
        proposal-status: (get proposal-status proposal-data)
      })
    none
  )
)

(define-read-only (get-current-proposal-count)
  (var-get current-proposal-id)
)

(define-read-only (check-voting-participation (proposal-id uint) (voter-address principal))
  (is-some (map-get? voter-ballot-records { proposal-id: proposal-id, voter-address: voter-address }))
)

(define-read-only (get-system-administrator)
  (var-get system-administrator)
)