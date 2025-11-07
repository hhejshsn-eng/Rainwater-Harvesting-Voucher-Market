;; title: installer-escrow
;; version: 1.0.0
;; summary: Escrow released on verified installation and first-fill proof
;; description: Secure payment escrow for rainwater harvesting installations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ESCROW-NOT-FOUND (err u201))
(define-constant ERR-INVALID-AMOUNT (err u202))
(define-constant ERR-ESCROW-ALREADY-EXISTS (err u203))
(define-constant ERR-INVALID-STATE (err u204))
(define-constant ERR-INSUFFICIENT-FUNDS (err u205))
(define-constant ERR-ALREADY-VERIFIED (err u206))
(define-constant ERR-NOT-INSTALLER (err u207))
(define-constant ERR-NOT-RECIPIENT (err u208))
(define-constant ERR-PROOF-NOT-SUBMITTED (err u209))
(define-constant ERR-ALREADY-RELEASED (err u210))

;; Escrow States
(define-constant STATE-CREATED u1)
(define-constant STATE-FUNDED u2)
(define-constant STATE-INSTALLATION-SUBMITTED u3)
(define-constant STATE-FIRST-FILL-SUBMITTED u4)
(define-constant STATE-COMPLETED u5)
(define-constant STATE-CANCELLED u6)

;; Data Variables
(define-data-var next-escrow-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data Maps
;; Escrow details
(define-map escrows
  uint
  {
    recipient: principal,
    installer: principal,
    amount: uint,
    state: uint,
    created-at: uint,
    region: (string-ascii 50),
    project-type: (string-ascii 100)
  }
)

;; Installation proof
(define-map installation-proofs
  uint
  {
    proof-hash: (buff 32),
    submitted-at: uint,
    verified: bool,
    verifier: (optional principal)
  }
)

;; First-fill proof
(define-map first-fill-proofs
  uint
  {
    proof-hash: (buff 32),
    submitted-at: uint,
    verified: bool,
    verifier: (optional principal)
  }
)

;; Authorized verifiers
(define-map authorized-verifiers
  principal
  bool
)

;; Escrow balances
(define-map escrow-balances
  uint
  uint
)

;; Admin Functions
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (ok (var-set contract-admin new-admin))
  )
)

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers verifier true)
    (ok true)
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-verifiers verifier false)
    (ok true)
  )
)

;; Create Escrow
(define-public (create-escrow (installer principal) (amount uint) (region (string-ascii 50)) (project-type (string-ascii 100)))
  (let
    (
      (escrow-id (var-get next-escrow-id))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (map-set escrows escrow-id {
      recipient: tx-sender,
      installer: installer,
      amount: amount,
      state: STATE-CREATED,
      created-at: stacks-block-height,
      region: region,
      project-type: project-type
    })
    
    (var-set next-escrow-id (+ escrow-id u1))
    (ok escrow-id)
  )
)

;; Fund Escrow
(define-public (fund-escrow (escrow-id uint))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get recipient escrow-info)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get state escrow-info) STATE-CREATED) ERR-INVALID-STATE)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? (get amount escrow-info) tx-sender (as-contract tx-sender)))
    
    ;; Update escrow state
    (map-set escrows escrow-id
      (merge escrow-info {state: STATE-FUNDED})
    )
    
    ;; Track balance
    (map-set escrow-balances escrow-id (get amount escrow-info))
    
    (ok true)
  )
)

;; Submit Installation Proof
(define-public (submit-installation-proof (escrow-id uint) (proof-hash (buff 32)))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get installer escrow-info)) ERR-NOT-INSTALLER)
    (asserts! (is-eq (get state escrow-info) STATE-FUNDED) ERR-INVALID-STATE)
    
    ;; Store proof
    (map-set installation-proofs escrow-id {
      proof-hash: proof-hash,
      submitted-at: stacks-block-height,
      verified: false,
      verifier: none
    })
    
    ;; Update escrow state
    (map-set escrows escrow-id
      (merge escrow-info {state: STATE-INSTALLATION-SUBMITTED})
    )
    
    (ok true)
  )
)

;; Verify Installation Proof
(define-public (verify-installation-proof (escrow-id uint))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
      (proof-info (unwrap! (map-get? installation-proofs escrow-id) ERR-PROOF-NOT-SUBMITTED))
    )
    (asserts! (default-to false (map-get? authorized-verifiers tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get state escrow-info) STATE-INSTALLATION-SUBMITTED) ERR-INVALID-STATE)
    (asserts! (not (get verified proof-info)) ERR-ALREADY-VERIFIED)
    
    ;; Update proof verification
    (map-set installation-proofs escrow-id
      (merge proof-info {verified: true, verifier: (some tx-sender)})
    )
    
    (ok true)
  )
)

;; Submit First-Fill Proof
(define-public (submit-first-fill-proof (escrow-id uint) (proof-hash (buff 32)))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
      (installation-proof (unwrap! (map-get? installation-proofs escrow-id) ERR-PROOF-NOT-SUBMITTED))
    )
    (asserts! (is-eq tx-sender (get recipient escrow-info)) ERR-NOT-RECIPIENT)
    (asserts! (is-eq (get state escrow-info) STATE-INSTALLATION-SUBMITTED) ERR-INVALID-STATE)
    (asserts! (get verified installation-proof) ERR-PROOF-NOT-SUBMITTED)
    
    ;; Store first-fill proof
    (map-set first-fill-proofs escrow-id {
      proof-hash: proof-hash,
      submitted-at: stacks-block-height,
      verified: false,
      verifier: none
    })
    
    ;; Update escrow state
    (map-set escrows escrow-id
      (merge escrow-info {state: STATE-FIRST-FILL-SUBMITTED})
    )
    
    (ok true)
  )
)

;; Verify First-Fill Proof
(define-public (verify-first-fill-proof (escrow-id uint))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
      (proof-info (unwrap! (map-get? first-fill-proofs escrow-id) ERR-PROOF-NOT-SUBMITTED))
    )
    (asserts! (default-to false (map-get? authorized-verifiers tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get state escrow-info) STATE-FIRST-FILL-SUBMITTED) ERR-INVALID-STATE)
    (asserts! (not (get verified proof-info)) ERR-ALREADY-VERIFIED)
    
    ;; Update proof verification
    (map-set first-fill-proofs escrow-id
      (merge proof-info {verified: true, verifier: (some tx-sender)})
    )
    
    (ok true)
  )
)

;; Release Funds
(define-public (release-funds (escrow-id uint))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
      (installation-proof (unwrap! (map-get? installation-proofs escrow-id) ERR-PROOF-NOT-SUBMITTED))
      (first-fill-proof (unwrap! (map-get? first-fill-proofs escrow-id) ERR-PROOF-NOT-SUBMITTED))
      (escrow-balance (default-to u0 (map-get? escrow-balances escrow-id)))
    )
    (asserts! (is-eq (get state escrow-info) STATE-FIRST-FILL-SUBMITTED) ERR-INVALID-STATE)
    (asserts! (get verified installation-proof) ERR-PROOF-NOT-SUBMITTED)
    (asserts! (get verified first-fill-proof) ERR-PROOF-NOT-SUBMITTED)
    (asserts! (> escrow-balance u0) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer funds to installer
    (try! (as-contract (stx-transfer? escrow-balance tx-sender (get installer escrow-info))))
    
    ;; Update escrow state
    (map-set escrows escrow-id
      (merge escrow-info {state: STATE-COMPLETED})
    )
    
    ;; Clear balance
    (map-set escrow-balances escrow-id u0)
    
    (ok true)
  )
)

;; Cancel Escrow
(define-public (cancel-escrow (escrow-id uint))
  (let
    (
      (escrow-info (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
      (escrow-balance (default-to u0 (map-get? escrow-balances escrow-id)))
    )
    (asserts! (is-eq tx-sender (get recipient escrow-info)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get state escrow-info) STATE-FUNDED) ERR-INVALID-STATE)
    
    ;; Refund to recipient
    (if (> escrow-balance u0)
      (try! (as-contract (stx-transfer? escrow-balance tx-sender (get recipient escrow-info))))
      true
    )
    
    ;; Update escrow state
    (map-set escrows escrow-id
      (merge escrow-info {state: STATE-CANCELLED})
    )
    
    ;; Clear balance
    (map-set escrow-balances escrow-id u0)
    
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-escrow (escrow-id uint))
  (ok (map-get? escrows escrow-id))
)

(define-read-only (get-installation-proof (escrow-id uint))
  (ok (map-get? installation-proofs escrow-id))
)

(define-read-only (get-first-fill-proof (escrow-id uint))
  (ok (map-get? first-fill-proofs escrow-id))
)

(define-read-only (get-escrow-balance (escrow-id uint))
  (ok (default-to u0 (map-get? escrow-balances escrow-id)))
)

(define-read-only (is-verifier (verifier principal))
  (ok (default-to false (map-get? authorized-verifiers verifier)))
)

(define-read-only (get-admin)
  (ok (var-get contract-admin))
)

