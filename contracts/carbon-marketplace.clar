;; CarbonX - Carbon Offset NFT Marketplace
;; A decentralized marketplace for trading verified carbon emission credits as NFTs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-not-authorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-retired (err u106))
(define-constant err-not-verifier (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-not-listed (err u109))
(define-constant err-listing-exists (err u110))

;; Data Variables
(define-data-var credit-id-nonce uint u0)
(define-data-var marketplace-fee-percentage uint u250) ;; 2.5% fee (250 basis points)
(define-data-var total-credits-minted uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var total-volume-traded uint u0)

;; Data Maps
;; Carbon Credit NFT ownership and metadata
(define-map carbon-credits
  uint
  {
    owner: principal,
    project-name: (string-ascii 100),
    tonnes-co2: uint,
    verification-standard: (string-ascii 50),
    vintage-year: uint,
    project-location: (string-ascii 100),
    minted-at: uint,
    verified: bool,
    retired: bool
  }
)

;; Marketplace listings
(define-map listings
  uint
  {
    seller: principal,
    price: uint,
    listed-at: uint
  }
)

;; Retired credits tracking
(define-map retired-credits
  uint
  {
    retired-by: principal,
    retired-at: uint,
    retirement-reason: (string-ascii 200)
  }
)

;; Authorized verifiers
(define-map verifiers principal bool)

;; User balances (number of credits owned)
(define-map user-balance principal uint)

;; User retired totals
(define-map user-retired-total principal uint)

;; Credit ownership history
(define-map ownership-history
  { credit-id: uint, index: uint }
  { owner: principal, timestamp: uint }
)

(define-map ownership-count uint uint)

;; Initialize contract owner as first verifier
(map-set verifiers contract-owner true)

;; Read-only functions

(define-read-only (get-credit (credit-id uint))
  (map-get? carbon-credits credit-id)
)

(define-read-only (get-listing (credit-id uint))
  (map-get? listings credit-id)
)

(define-read-only (get-retired-info (credit-id uint))
  (map-get? retired-credits credit-id)
)

(define-read-only (is-verifier (address principal))
  (default-to false (map-get? verifiers address))
)

(define-read-only (get-user-balance (user principal))
  (default-to u0 (map-get? user-balance user))
)

(define-read-only (get-user-retired-total (user principal))
  (default-to u0 (map-get? user-retired-total user))
)

(define-read-only (get-marketplace-fee)
  (var-get marketplace-fee-percentage)
)

(define-read-only (get-total-credits-minted)
  (var-get total-credits-minted)
)

(define-read-only (get-total-credits-retired)
  (var-get total-credits-retired)
)

(define-read-only (get-total-volume-traded)
  (var-get total-volume-traded)
)

(define-read-only (get-credit-owner (credit-id uint))
  (match (map-get? carbon-credits credit-id)
    credit (ok (get owner credit))
    err-not-found
  )
)

(define-read-only (is-credit-retired (credit-id uint))
  (match (map-get? carbon-credits credit-id)
    credit (ok (get retired credit))
    err-not-found
  )
)

(define-read-only (calculate-marketplace-fee (price uint))
  (/ (* price (var-get marketplace-fee-percentage)) u10000)
)

(define-read-only (get-ownership-history (credit-id uint) (index uint))
  (map-get? ownership-history { credit-id: credit-id, index: index })
)

(define-read-only (get-ownership-count (credit-id uint))
  (default-to u0 (map-get? ownership-count credit-id))
)

;; Private functions

(define-private (add-to-balance (user principal) (amount uint))
  (let ((current-balance (get-user-balance user)))
    (map-set user-balance user (+ current-balance amount))
  )
)

(define-private (subtract-from-balance (user principal) (amount uint))
  (let ((current-balance (get-user-balance user)))
    (if (>= current-balance amount)
      (begin
        (map-set user-balance user (- current-balance amount))
        (ok true)
      )
      err-insufficient-funds
    )
  )
)

(define-private (record-ownership (credit-id uint) (owner principal))
  (begin
    (let (
      (count (get-ownership-count credit-id))
      (new-count (+ count u1))
    )
      (map-set ownership-history
        { credit-id: credit-id, index: count }
        { owner: owner, timestamp: stacks-block-height }
      )
      (map-set ownership-count credit-id new-count)
    )
    true
  )
)

;; Public functions

;; Admin functions

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set verifiers verifier true))
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set verifiers verifier false))
  )
)

(define-public (update-marketplace-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10% fee
    (ok (var-set marketplace-fee-percentage new-fee))
  )
)

;; Core marketplace functions

(define-public (mint-carbon-credit
    (project-name (string-ascii 100))
    (tonnes-co2 uint)
    (verification-standard (string-ascii 50))
    (vintage-year uint)
    (project-location (string-ascii 100))
  )
  (let (
    (new-credit-id (var-get credit-id-nonce))
  )
    (asserts! (is-verifier tx-sender) err-not-verifier)
    (asserts! (> tonnes-co2 u0) err-invalid-amount)
    (asserts! (>= vintage-year u2000) err-invalid-amount)
    (asserts! (<= vintage-year u2100) err-invalid-amount)
    
    (map-set carbon-credits new-credit-id {
      owner: tx-sender,
      project-name: project-name,
      tonnes-co2: tonnes-co2,
      verification-standard: verification-standard,
      vintage-year: vintage-year,
      project-location: project-location,
      minted-at: stacks-block-height,
      verified: true,
      retired: false
    })
    
    (record-ownership new-credit-id tx-sender)
    (add-to-balance tx-sender u1)
    (var-set credit-id-nonce (+ new-credit-id u1))
    (var-set total-credits-minted (+ (var-get total-credits-minted) u1))
    
    (ok new-credit-id)
  )
)

(define-public (list-credit (credit-id uint) (price uint))
  (let (
    (credit (unwrap! (map-get? carbon-credits credit-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner credit)) err-not-authorized)
    (asserts! (not (get retired credit)) err-already-retired)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (is-none (map-get? listings credit-id)) err-listing-exists)
    
    (ok (map-set listings credit-id {
      seller: tx-sender,
      price: price,
      listed-at: stacks-block-height
    }))
  )
)

(define-public (unlist-credit (credit-id uint))
  (let (
    (listing (unwrap! (map-get? listings credit-id) err-not-listed))
    (credit (unwrap! (map-get? carbon-credits credit-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get seller listing)) err-not-authorized)
    (ok (map-delete listings credit-id))
  )
)

(define-public (buy-credit (credit-id uint))
  (let (
    (listing (unwrap! (map-get? listings credit-id) err-not-listed))
    (credit (unwrap! (map-get? carbon-credits credit-id) err-not-found))
    (seller (get seller listing))
    (price (get price listing))
    (marketplace-fee (calculate-marketplace-fee price))
    (seller-proceeds (- price marketplace-fee))
  )
    (asserts! (not (is-eq tx-sender seller)) err-not-authorized)
    (asserts! (not (get retired credit)) err-already-retired)
    
    ;; Transfer payment to seller
    (try! (stx-transfer? seller-proceeds tx-sender seller))
    
    ;; Transfer marketplace fee to contract owner
    (try! (stx-transfer? marketplace-fee tx-sender contract-owner))
    
    ;; Update ownership
    (map-set carbon-credits credit-id (merge credit { owner: tx-sender }))
    
    ;; Update balances
    (try! (subtract-from-balance seller u1))
    (add-to-balance tx-sender u1)
    
    ;; Record ownership change
    (record-ownership credit-id tx-sender)
    
    ;; Remove listing
    (map-delete listings credit-id)
    
    ;; Update volume
    (var-set total-volume-traded (+ (var-get total-volume-traded) price))
    
    (ok true)
  )
)

(define-public (transfer-credit (credit-id uint) (recipient principal))
  (let (
    (credit (unwrap! (map-get? carbon-credits credit-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner credit)) err-not-authorized)
    (asserts! (not (get retired credit)) err-already-retired)
    (asserts! (is-none (map-get? listings credit-id)) err-listing-exists)
    
    ;; Update ownership
    (map-set carbon-credits credit-id (merge credit { owner: recipient }))
    
    ;; Update balances
    (try! (subtract-from-balance tx-sender u1))
    (add-to-balance recipient u1)
    
    ;; Record ownership change
    (record-ownership credit-id recipient)
    
    (ok true)
  )
)

(define-public (retire-credit (credit-id uint) (reason (string-ascii 200)))
  (let (
    (credit (unwrap! (map-get? carbon-credits credit-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner credit)) err-not-authorized)
    (asserts! (not (get retired credit)) err-already-retired)
    
    ;; Remove from marketplace if listed
    (match (map-get? listings credit-id)
      listing (map-delete listings credit-id)
      true
    )
    
    ;; Mark as retired
    (map-set carbon-credits credit-id (merge credit { retired: true }))
    
    ;; Record retirement
    (map-set retired-credits credit-id {
      retired-by: tx-sender,
      retired-at: stacks-block-height,
      retirement-reason: reason
    })
    
    ;; Update user retired total
    (let ((current-retired (get-user-retired-total tx-sender)))
      (map-set user-retired-total tx-sender (+ current-retired u1))
    )
    
    ;; Update global retired count
    (var-set total-credits-retired (+ (var-get total-credits-retired) u1))
    
    (ok true)
  )
)

(define-public (update-credit-price (credit-id uint) (new-price uint))
  (let (
    (listing (unwrap! (map-get? listings credit-id) err-not-listed))
  )
    (asserts! (is-eq tx-sender (get seller listing)) err-not-authorized)
    (asserts! (> new-price u0) err-invalid-price)
    
    (ok (map-set listings credit-id (merge listing { price: new-price })))
  )
)

;; title: carbon-marketplace
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

