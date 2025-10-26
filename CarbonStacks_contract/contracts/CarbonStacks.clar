;; title: CarbonStacks
;; version: 1.0.0
;; summary: A carbon credit trading contract that tokenizes verified carbon offsets
;; description: This contract enables users to mint, retire, trade, and donate carbon credits transparently on-chain.
;;              Carbon credits represent verified carbon offsets and can be tracked throughout their lifecycle.

;; traits
;;

;; token definitions
(define-fungible-token carbon-credit)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-credit-not-found (err u104))
(define-constant err-already-retired (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-verifier-not-found (err u107))
(define-constant err-not-verified (err u108))

;; data vars
(define-data-var total-credits-issued uint u0)
(define-data-var total-credits-retired uint u0)

;; data maps

;; Track authorized verifiers who can issue carbon credits
(define-map authorized-verifiers principal bool)

;; Track individual carbon credit batches with metadata
(define-map credit-batches
  uint
  {
    issuer: principal,
    verifier: principal,
    amount: uint,
    project-id: (string-ascii 64),
    vintage-year: uint,
    retired: bool,
    retired-by: (optional principal),
    retirement-timestamp: (optional uint)
  }
)

;; Track credit batch counter
(define-data-var batch-counter uint u0)

;; Track total retired credits per user
(define-map user-retired-credits principal uint)

;; Track donation records
(define-map donation-records
  { donor: principal, recipient: principal, donation-id: uint }
  { amount: uint, timestamp: uint, message: (optional (string-utf8 256)) }
)

(define-data-var donation-counter uint u0)

;; public functions

;; Initialize contract - add contract owner as first verifier
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-verifiers contract-owner true))
  )
)

;; Add authorized verifier (only contract owner)
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-verifiers verifier true))
  )
)

;; Remove authorized verifier (only contract owner)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-verifiers verifier))
  )
)

;; Mint new carbon credits (only authorized verifiers)
(define-public (mint-credits
  (recipient principal)
  (amount uint)
  (project-id (string-ascii 64))
  (vintage-year uint))
  (let
    (
      (batch-id (+ (var-get batch-counter) u1))
      (is-verifier (default-to false (map-get? authorized-verifiers tx-sender)))
    )
    (asserts! is-verifier err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Mint tokens to recipient
    (try! (ft-mint? carbon-credit amount recipient))

    ;; Record batch metadata
    (map-set credit-batches batch-id {
      issuer: recipient,
      verifier: tx-sender,
      amount: amount,
      project-id: project-id,
      vintage-year: vintage-year,
      retired: false,
      retired-by: none,
      retirement-timestamp: none
    })

    ;; Update counters
    (var-set batch-counter batch-id)
    (var-set total-credits-issued (+ (var-get total-credits-issued) amount))

    (ok batch-id)
  )
)

;; Transfer carbon credits to another user
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? carbon-credit amount sender recipient))
    (print {
      event: "transfer",
      sender: sender,
      recipient: recipient,
      amount: amount,
      memo: memo
    })
    (ok true)
  )
)

;; Retire carbon credits (permanently remove from circulation)
(define-public (retire-credits (amount uint) (reason (optional (string-utf8 256))))
  (let
    (
      (caller-balance (ft-get-balance carbon-credit tx-sender))
      (current-retired (default-to u0 (map-get? user-retired-credits tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= caller-balance amount) err-insufficient-balance)

    ;; Burn the tokens
    (try! (ft-burn? carbon-credit amount tx-sender))

    ;; Update retirement statistics
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))
    (map-set user-retired-credits tx-sender (+ current-retired amount))

    ;; Emit retirement event
    (print {
      event: "retirement",
      user: tx-sender,
      amount: amount,
      reason: reason,
      timestamp: stacks-block-height
    })

    (ok true)
  )
)

;; Donate carbon credits to another user
(define-public (donate-credits
  (recipient principal)
  (amount uint)
  (message (optional (string-utf8 256))))
  (let
    (
      (donation-id (+ (var-get donation-counter) u1))
      (caller-balance (ft-get-balance carbon-credit tx-sender))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= caller-balance amount) err-insufficient-balance)

    ;; Transfer tokens to recipient
    (try! (ft-transfer? carbon-credit amount tx-sender recipient))

    ;; Record donation
    (map-set donation-records
      { donor: tx-sender, recipient: recipient, donation-id: donation-id }
      { amount: amount, timestamp: stacks-block-height, message: message }
    )

    (var-set donation-counter donation-id)

    ;; Emit donation event
    (print {
      event: "donation",
      donor: tx-sender,
      recipient: recipient,
      amount: amount,
      message: message,
      timestamp: stacks-block-height
    })

    (ok donation-id)
  )
)

;; Retire credits on behalf of someone (after receiving donation)
(define-public (retire-donated-credits
  (amount uint)
  (on-behalf-of principal)
  (reason (optional (string-utf8 256))))
  (let
    (
      (caller-balance (ft-get-balance carbon-credit tx-sender))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= caller-balance amount) err-insufficient-balance)

    ;; Burn the tokens
    (try! (ft-burn? carbon-credit amount tx-sender))

    ;; Update retirement statistics
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))

    ;; Emit retirement event
    (print {
      event: "retirement-on-behalf",
      retired-by: tx-sender,
      on-behalf-of: on-behalf-of,
      amount: amount,
      reason: reason,
      timestamp: stacks-block-height
    })

    (ok true)
  )
)

;; read only functions

;; Get carbon credit balance for a user
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance carbon-credit account))
)

;; Get total supply of carbon credits
(define-read-only (get-total-supply)
  (ok (ft-get-supply carbon-credit))
)

;; Get total credits issued
(define-read-only (get-total-issued)
  (ok (var-get total-credits-issued))
)

;; Get total credits retired
(define-read-only (get-total-retired)
  (ok (var-get total-credits-retired))
)

;; Get user's total retired credits
(define-read-only (get-user-retired (user principal))
  (ok (default-to u0 (map-get? user-retired-credits user)))
)

;; Check if a principal is an authorized verifier
(define-read-only (is-verifier (account principal))
  (ok (default-to false (map-get? authorized-verifiers account)))
)

;; Get credit batch information
(define-read-only (get-batch-info (batch-id uint))
  (ok (map-get? credit-batches batch-id))
)

;; Get donation record
(define-read-only (get-donation-record
  (donor principal)
  (recipient principal)
  (donation-id uint))
  (ok (map-get? donation-records { donor: donor, recipient: recipient, donation-id: donation-id }))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-issued: (var-get total-credits-issued),
    total-retired: (var-get total-credits-retired),
    current-supply: (ft-get-supply carbon-credit),
    total-batches: (var-get batch-counter)
  })
)

;; Get token name
(define-read-only (get-name)
  (ok "Carbon Credit")
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok "CC")
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok u6)
)

;; Get token URI
(define-read-only (get-token-uri)
  (ok (some u"https://carbonstacks.io/metadata"))
)

;; private functions
;;
