;; title: harvest-voucher
;; version: 1.0.0
;; summary: ERC-1155 style vouchers with region and installer constraints
;; description: Multi-token voucher system for rainwater harvesting subsidies

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-REGION (err u103))
(define-constant ERR-NOT-AUTHORIZED-INSTALLER (err u104))
(define-constant ERR-VOUCHER-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-REDEEMED (err u106))
(define-constant ERR-INVALID-VOUCHER-TYPE (err u107))

;; Data Variables
(define-data-var next-voucher-id uint u1)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; Data Maps
;; Voucher balances: (owner, voucher-id) -> amount
(define-map voucher-balances 
  {owner: principal, voucher-id: uint} 
  uint
)

;; Voucher metadata: voucher-id -> voucher details
(define-map voucher-metadata
  uint
  {
    voucher-type: (string-ascii 50),
    region: (string-ascii 50),
    value: uint,
    total-supply: uint,
    active: bool
  }
)

;; Regional eligibility: (principal, region) -> eligible
(define-map regional-eligibility
  {recipient: principal, region: (string-ascii 50)}
  bool
)

;; Authorized installers: (principal, region) -> authorized
(define-map authorized-installers
  {installer: principal, region: (string-ascii 50)}
  bool
)

;; Redeemed vouchers tracking
(define-map voucher-redemptions
  {owner: principal, voucher-id: uint, redemption-id: uint}
  {
    redeemed-at: uint,
    installer: principal,
    amount: uint
  }
)

(define-data-var next-redemption-id uint u1)

;; Admin Functions
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (ok (var-set contract-admin new-admin))
  )
)

;; Voucher Creation
(define-public (create-voucher-type (voucher-type (string-ascii 50)) (region (string-ascii 50)) (value uint))
  (let
    (
      (voucher-id (var-get next-voucher-id))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> value u0) ERR-INVALID-AMOUNT)
    
    (map-set voucher-metadata voucher-id {
      voucher-type: voucher-type,
      region: region,
      value: value,
      total-supply: u0,
      active: true
    })
    
    (var-set next-voucher-id (+ voucher-id u1))
    (ok voucher-id)
  )
)

;; Mint Vouchers
(define-public (mint-vouchers (recipient principal) (voucher-id uint) (amount uint) (region (string-ascii 50)))
  (let
    (
      (current-balance (default-to u0 (map-get? voucher-balances {owner: recipient, voucher-id: voucher-id})))
      (voucher-info (unwrap! (map-get? voucher-metadata voucher-id) ERR-VOUCHER-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (get active voucher-info) ERR-INVALID-VOUCHER-TYPE)
    (asserts! (is-eq (get region voucher-info) region) ERR-INVALID-REGION)
    
    ;; Grant regional eligibility
    (map-set regional-eligibility {recipient: recipient, region: region} true)
    
    ;; Update balance
    (map-set voucher-balances 
      {owner: recipient, voucher-id: voucher-id}
      (+ current-balance amount)
    )
    
    ;; Update total supply
    (map-set voucher-metadata voucher-id
      (merge voucher-info {total-supply: (+ (get total-supply voucher-info) amount)})
    )
    
    (ok true)
  )
)

;; Transfer Vouchers
(define-public (transfer-voucher (voucher-id uint) (amount uint) (sender principal) (recipient principal))
  (let
    (
      (sender-balance (default-to u0 (map-get? voucher-balances {owner: sender, voucher-id: voucher-id})))
      (recipient-balance (default-to u0 (map-get? voucher-balances {owner: recipient, voucher-id: voucher-id})))
      (voucher-info (unwrap! (map-get? voucher-metadata voucher-id) ERR-VOUCHER-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    
    ;; Update sender balance
    (map-set voucher-balances
      {owner: sender, voucher-id: voucher-id}
      (- sender-balance amount)
    )
    
    ;; Update recipient balance
    (map-set voucher-balances
      {owner: recipient, voucher-id: voucher-id}
      (+ recipient-balance amount)
    )
    
    ;; Transfer regional eligibility
    (map-set regional-eligibility 
      {recipient: recipient, region: (get region voucher-info)} 
      true
    )
    
    (ok true)
  )
)

;; Authorize Installer
(define-public (authorize-installer (installer principal) (region (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-installers {installer: installer, region: region} true)
    (ok true)
  )
)

;; Revoke Installer Authorization
(define-public (revoke-installer (installer principal) (region (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (map-set authorized-installers {installer: installer, region: region} false)
    (ok true)
  )
)

;; Redeem Voucher
(define-public (redeem-voucher (voucher-id uint) (amount uint) (installer principal))
  (let
    (
      (owner-balance (default-to u0 (map-get? voucher-balances {owner: tx-sender, voucher-id: voucher-id})))
      (voucher-info (unwrap! (map-get? voucher-metadata voucher-id) ERR-VOUCHER-NOT-FOUND))
      (redemption-id (var-get next-redemption-id))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= owner-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (get active voucher-info) ERR-INVALID-VOUCHER-TYPE)
    
    ;; Check installer authorization for region
    (asserts! 
      (default-to false (map-get? authorized-installers {installer: installer, region: (get region voucher-info)}))
      ERR-NOT-AUTHORIZED-INSTALLER
    )
    
    ;; Check regional eligibility
    (asserts!
      (default-to false (map-get? regional-eligibility {recipient: tx-sender, region: (get region voucher-info)}))
      ERR-INVALID-REGION
    )
    
    ;; Burn vouchers
    (map-set voucher-balances
      {owner: tx-sender, voucher-id: voucher-id}
      (- owner-balance amount)
    )
    
    ;; Record redemption
    (map-set voucher-redemptions
      {owner: tx-sender, voucher-id: voucher-id, redemption-id: redemption-id}
      {
        redeemed-at: stacks-block-height,
        installer: installer,
        amount: amount
      }
    )
    
    (var-set next-redemption-id (+ redemption-id u1))
    (ok redemption-id)
  )
)

;; Deactivate Voucher Type
(define-public (deactivate-voucher-type (voucher-id uint))
  (let
    (
      (voucher-info (unwrap! (map-get? voucher-metadata voucher-id) ERR-VOUCHER-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    
    (map-set voucher-metadata voucher-id
      (merge voucher-info {active: false})
    )
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-balance (owner principal) (voucher-id uint))
  (ok (default-to u0 (map-get? voucher-balances {owner: owner, voucher-id: voucher-id})))
)

(define-read-only (get-voucher-info (voucher-id uint))
  (ok (map-get? voucher-metadata voucher-id))
)

(define-read-only (is-authorized-installer (installer principal) (region (string-ascii 50)))
  (ok (default-to false (map-get? authorized-installers {installer: installer, region: region})))
)

(define-read-only (is-regionally-eligible (recipient principal) (region (string-ascii 50)))
  (ok (default-to false (map-get? regional-eligibility {recipient: recipient, region: region})))
)

(define-read-only (get-redemption (owner principal) (voucher-id uint) (redemption-id uint))
  (ok (map-get? voucher-redemptions {owner: owner, voucher-id: voucher-id, redemption-id: redemption-id}))
)

(define-read-only (get-admin)
  (ok (var-get contract-admin))
)

