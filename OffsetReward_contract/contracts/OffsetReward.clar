;; title: OffsetReward
;; version: 1.0.0
;; summary: Distributes token rewards to users based on their verifiable carbon offset contributions
;; description: This contract manages carbon offset tracking and reward distribution.
;;              Users can register offset contributions, which are verified by authorized validators.
;;              Once verified, users can claim rewards proportional to their carbon offset amount.

;; traits
;;

;; token definitions
;; Define a fungible token for rewards
(define-fungible-token offset-reward-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-validator (err u101))
(define-constant err-already-verified (err u102))
(define-constant err-not-verified (err u103))
(define-constant err-already-claimed (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-not-found (err u107))
(define-constant err-validator-exists (err u108))

;; Reward rate: tokens per kg of CO2 offset (scaled by 1000 for precision)
;; Default: 10 tokens per kg = 10000 (scaled)
(define-constant reward-rate u10000)
(define-constant scale-factor u1000)

;; data vars
;;
(define-data-var total-offsets-verified uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var offset-id-nonce uint u0)

;; data maps
;;

;; Track authorized validators
(define-map validators principal bool)

;; Track offset contributions
;; Key: offset-id, Value: offset details
(define-map offset-contributions
  uint
  {
    contributor: principal,
    amount-kg: uint,  ;; Amount of CO2 offset in kilograms
    verified: bool,
    verified-by: (optional principal),
    claimed: bool,
    timestamp: uint
  }
)

;; Track user offset IDs for easy lookup
(define-map user-offsets principal (list 100 uint))

;; Track total offsets per user
(define-map user-total-offsets principal uint)

;; Track total rewards claimed per user
(define-map user-total-rewards principal uint)

;; public functions
;;

;; Initialize contract and mint initial reward token supply to contract
(define-public (initialize (initial-supply uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (ft-mint? offset-reward-token initial-supply (as-contract tx-sender)))
    (ok true)
  )
)

;; Add a validator
(define-public (add-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? validators validator)) err-validator-exists)
    (ok (map-set validators validator true))
  )
)

;; Remove a validator
(define-public (remove-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete validators validator))
  )
)

;; Register a carbon offset contribution
(define-public (register-offset (amount-kg uint))
  (let
    (
      (offset-id (+ (var-get offset-id-nonce) u1))
      (current-offsets (default-to (list) (map-get? user-offsets tx-sender)))
    )
    (asserts! (> amount-kg u0) err-invalid-amount)

    ;; Create offset record
    (map-set offset-contributions offset-id
      {
        contributor: tx-sender,
        amount-kg: amount-kg,
        verified: false,
        verified-by: none,
        claimed: false,
        timestamp: stacks-block-height
      }
    )

    ;; Update user's offset list
    (map-set user-offsets tx-sender (unwrap-panic (as-max-len? (append current-offsets offset-id) u100)))

    ;; Increment nonce
    (var-set offset-id-nonce offset-id)

    (ok offset-id)
  )
)

;; Verify an offset contribution (validator only)
(define-public (verify-offset (offset-id uint))
  (let
    (
      (offset (unwrap! (map-get? offset-contributions offset-id) err-not-found))
      (user-total (default-to u0 (map-get? user-total-offsets (get contributor offset))))
    )
    (asserts! (is-validator tx-sender) err-not-validator)
    (asserts! (not (get verified offset)) err-already-verified)

    ;; Update offset record
    (map-set offset-contributions offset-id
      (merge offset {
        verified: true,
        verified-by: (some tx-sender)
      })
    )

    ;; Update user total offsets
    (map-set user-total-offsets
      (get contributor offset)
      (+ user-total (get amount-kg offset))
    )

    ;; Update global total
    (var-set total-offsets-verified (+ (var-get total-offsets-verified) (get amount-kg offset)))

    (ok true)
  )
)

;; Claim rewards for a verified offset
(define-public (claim-reward (offset-id uint))
  (let
    (
      (offset (unwrap! (map-get? offset-contributions offset-id) err-not-found))
      (reward-amount (calculate-reward (get amount-kg offset)))
      (user-rewards (default-to u0 (map-get? user-total-rewards tx-sender)))
    )
    (asserts! (is-eq (get contributor offset) tx-sender) err-owner-only)
    (asserts! (get verified offset) err-not-verified)
    (asserts! (not (get claimed offset)) err-already-claimed)

    ;; Mark as claimed
    (map-set offset-contributions offset-id
      (merge offset { claimed: true })
    )

    ;; Transfer rewards from contract to user
    (try! (as-contract (ft-transfer? offset-reward-token reward-amount tx-sender (get contributor offset))))

    ;; Update user total rewards
    (map-set user-total-rewards tx-sender (+ user-rewards reward-amount))

    ;; Update global total
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))

    (ok reward-amount)
  )
)

;; Claim multiple rewards at once
(define-public (claim-multiple-rewards (offset-ids (list 50 uint)))
  (ok (map claim-reward-internal offset-ids))
)

;; read only functions
;;

;; Check if address is a validator
(define-read-only (is-validator (address principal))
  (default-to false (map-get? validators address))
)

;; Get offset details
(define-read-only (get-offset (offset-id uint))
  (map-get? offset-contributions offset-id)
)

;; Get user's offset IDs
(define-read-only (get-user-offsets (user principal))
  (default-to (list) (map-get? user-offsets user))
)

;; Get user's total verified offsets
(define-read-only (get-user-total-offsets (user principal))
  (default-to u0 (map-get? user-total-offsets user))
)

;; Get user's total rewards claimed
(define-read-only (get-user-total-rewards (user principal))
  (default-to u0 (map-get? user-total-rewards user))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-offsets-verified: (var-get total-offsets-verified),
    total-rewards-distributed: (var-get total-rewards-distributed),
    total-offset-records: (var-get offset-id-nonce),
    contract-token-balance: (ft-get-balance offset-reward-token (as-contract tx-sender))
  }
)

;; Calculate reward for a given offset amount
(define-read-only (calculate-reward (amount-kg uint))
  (/ (* amount-kg reward-rate) scale-factor)
)

;; Get token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance offset-reward-token account))
)

;; private functions
;;

;; Internal function for claiming rewards (used by claim-multiple-rewards)
(define-private (claim-reward-internal (offset-id uint))
  (match (claim-reward offset-id)
    success success
    error u0
  )
)
