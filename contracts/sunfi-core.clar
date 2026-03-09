;; SunFi - Solar Power Tokenization Platform
;; A comprehensive smart contract for tokenizing and trading solar energy production

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-capacity (err u106))
(define-constant err-not-verified (err u107))
(define-constant err-already-verified (err u108))
(define-constant err-already-minted (err u109))
(define-constant err-exceeds-capacity (err u110))
(define-constant err-invalid-order (err u111))
(define-constant err-order-not-found (err u112))
(define-constant err-cannot-fill-order (err u113))
(define-constant err-invalid-installation (err u114))

;; Data Variables
(define-data-var installation-nonce uint u0)
(define-data-var production-nonce uint u0)
(define-data-var order-nonce uint u0)
(define-data-var total-energy-produced uint u0)
(define-data-var total-energy-tokenized uint u0)
(define-data-var total-trades uint u0)
(define-data-var platform-fee-rate uint u25) ;; 0.25% (25/10000)

;; Data Maps

;; Solar installation registry
(define-map solar-installations
  { installation-id: uint }
  {
    owner: principal,
    capacity-kwh: uint,
    location: (string-ascii 100),
    installation-date: uint,
    total-production: uint,
    active: bool
  }
)

;; Track installations by owner
(define-map owner-installations
  { owner: principal, installation-id: uint }
  { exists: bool }
)

;; Energy production records
(define-map energy-production
  { production-id: uint }
  {
    installation-id: uint,
    production-kwh: uint,
    timestamp: uint,
    verified: bool,
    verifier: (optional principal),
    minted: bool
  }
)

;; Track production by installation
(define-map installation-production
  { installation-id: uint, production-id: uint }
  { exists: bool }
)

;; Energy token balances
(define-map token-balances
  { owner: principal }
  { balance: uint }
)

;; Authorized verifiers
(define-map verifiers
  { verifier: principal }
  { authorized: bool, verification-count: uint }
)

;; Trade orders (buy and sell)
(define-map trade-orders
  { order-id: uint }
  {
    creator: principal,
    order-type: (string-ascii 4), ;; "buy" or "sell"
    quantity: uint,
    price-per-token: uint,
    filled: uint,
    active: bool,
    created-at: uint
  }
)

;; Trade execution history
(define-map trade-history
  { trade-id: uint }
  {
    order-id: uint,
    buyer: principal,
    seller: principal,
    quantity: uint,
    price-per-token: uint,
    timestamp: uint
  }
)

;; Read-only functions

(define-read-only (get-installation (installation-id uint))
  (map-get? solar-installations { installation-id: installation-id })
)

(define-read-only (get-production-record (production-id uint))
  (map-get? energy-production { production-id: production-id })
)

(define-read-only (get-token-balance (owner principal))
  (default-to { balance: u0 } (map-get? token-balances { owner: owner }))
)

(define-read-only (get-verifier (verifier principal))
  (map-get? verifiers { verifier: verifier })
)

(define-read-only (get-trade-order (order-id uint))
  (map-get? trade-orders { order-id: order-id })
)

(define-read-only (get-platform-stats)
  {
    total-installations: (var-get installation-nonce),
    total-production-records: (var-get production-nonce),
    total-energy-produced: (var-get total-energy-produced),
    total-energy-tokenized: (var-get total-energy-tokenized),
    total-trades: (var-get total-trades),
    total-orders: (var-get order-nonce)
  }
)

(define-read-only (is-verifier (account principal))
  (match (map-get? verifiers { verifier: account })
    verifier-data (get authorized verifier-data)
    false
  )
)

(define-read-only (owns-installation (owner principal) (installation-id uint))
  (match (map-get? owner-installations { owner: owner, installation-id: installation-id })
    record (get exists record)
    false
  )
)

;; Public functions

;; Register a new solar installation
(define-public (register-installation (capacity-kwh uint) (location (string-ascii 100)))
  (let
    (
      (installation-id (+ (var-get installation-nonce) u1))
    )
    (asserts! (> capacity-kwh u0) err-invalid-capacity)
    (asserts! (> (len location) u0) err-invalid-installation)
    
    (map-set solar-installations
      { installation-id: installation-id }
      {
        owner: tx-sender,
        capacity-kwh: capacity-kwh,
        location: location,
        installation-date: stacks-block-height,
        total-production: u0,
        active: true
      }
    )
    
    (map-set owner-installations
      { owner: tx-sender, installation-id: installation-id }
      { exists: true }
    )
    
    (var-set installation-nonce installation-id)
    (ok installation-id)
  )
)

;; Record energy production for an installation
(define-public (record-production (installation-id uint) (production-kwh uint))
  (let
    (
      (installation (unwrap! (get-installation installation-id) err-not-found))
      (production-id (+ (var-get production-nonce) u1))
    )
    (asserts! (is-eq (get owner installation) tx-sender) err-unauthorized)
    (asserts! (get active installation) err-invalid-installation)
    (asserts! (> production-kwh u0) err-invalid-amount)
    (asserts! (<= production-kwh (get capacity-kwh installation)) err-exceeds-capacity)
    
    (map-set energy-production
      { production-id: production-id }
      {
        installation-id: installation-id,
        production-kwh: production-kwh,
        timestamp: stacks-block-height,
        verified: false,
        verifier: none,
        minted: false
      }
    )
    
    (map-set installation-production
      { installation-id: installation-id, production-id: production-id }
      { exists: true }
    )
    
    (var-set production-nonce production-id)
    (var-set total-energy-produced (+ (var-get total-energy-produced) production-kwh))
    
    (ok production-id)
  )
)

;; Verify energy production (verifier only)
(define-public (verify-production (production-id uint))
  (let
    (
      (production (unwrap! (get-production-record production-id) err-not-found))
      (verifier-data (unwrap! (get-verifier tx-sender) err-unauthorized))
    )
    (asserts! (get authorized verifier-data) err-unauthorized)
    (asserts! (not (get verified production)) err-already-verified)
    
    (map-set energy-production
      { production-id: production-id }
      (merge production { verified: true, verifier: (some tx-sender) })
    )
    
    (map-set verifiers
      { verifier: tx-sender }
      (merge verifier-data { verification-count: (+ (get verification-count verifier-data) u1) })
    )
    
    (ok true)
  )
)

;; Mint energy tokens from verified production
(define-public (mint-energy-tokens (production-id uint))
  (let
    (
      (production (unwrap! (get-production-record production-id) err-not-found))
      (installation (unwrap! (get-installation (get installation-id production)) err-not-found))
      (current-balance (get balance (get-token-balance tx-sender)))
    )
    (asserts! (is-eq (get owner installation) tx-sender) err-unauthorized)
    (asserts! (get verified production) err-not-verified)
    (asserts! (not (get minted production)) err-already-minted)
    
    (map-set energy-production
      { production-id: production-id }
      (merge production { minted: true })
    )
    
    (map-set token-balances
      { owner: tx-sender }
      { balance: (+ current-balance (get production-kwh production)) }
    )
    
    (map-set solar-installations
      { installation-id: (get installation-id production) }
      (merge installation { total-production: (+ (get total-production installation) (get production-kwh production)) })
    )
    
    (var-set total-energy-tokenized (+ (var-get total-energy-tokenized) (get production-kwh production)))
    
    (ok (get production-kwh production))
  )
)

;; Create a trade order (buy or sell)
(define-public (create-order (order-type (string-ascii 4)) (quantity uint) (price-per-token uint))
  (let
    (
      (order-id (+ (var-get order-nonce) u1))
      (seller-balance (get balance (get-token-balance tx-sender)))
    )
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> price-per-token u0) err-invalid-amount)
    (asserts! (or (is-eq order-type "buy") (is-eq order-type "sell")) err-invalid-order)
    
    ;; If selling, ensure seller has enough tokens
    (if (is-eq order-type "sell")
      (asserts! (>= seller-balance quantity) err-insufficient-balance)
      true
    )
    
    (map-set trade-orders
      { order-id: order-id }
      {
        creator: tx-sender,
        order-type: order-type,
        quantity: quantity,
        price-per-token: price-per-token,
        filled: u0,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    (var-set order-nonce order-id)
    (ok order-id)
  )
)

;; Fill a trade order
(define-public (fill-order (order-id uint) (fill-quantity uint))
  (let
    (
      (order (unwrap! (get-trade-order order-id) err-order-not-found))
      (remaining-quantity (- (get quantity order) (get filled order)))
      (actual-fill (if (<= fill-quantity remaining-quantity) fill-quantity remaining-quantity))
      (total-cost (* actual-fill (get price-per-token order)))
      (buyer-balance (get balance (get-token-balance tx-sender)))
      (seller-balance (get balance (get-token-balance (get creator order))))
    )
    (asserts! (get active order) err-order-not-found)
    (asserts! (> actual-fill u0) err-invalid-amount)
    (asserts! (<= actual-fill remaining-quantity) err-cannot-fill-order)
    (asserts! (not (is-eq tx-sender (get creator order))) err-unauthorized)
    
    (if (is-eq (get order-type order) "sell")
      ;; Filling a sell order (tx-sender is buying)
      (begin
        (asserts! (>= seller-balance actual-fill) err-insufficient-balance)
        
        ;; Transfer tokens from seller to buyer
        (map-set token-balances
          { owner: (get creator order) }
          { balance: (- seller-balance actual-fill) }
        )
        (map-set token-balances
          { owner: tx-sender }
          { balance: (+ buyer-balance actual-fill) }
        )
      )
      ;; Filling a buy order (tx-sender is selling)
      (begin
        (asserts! (>= buyer-balance actual-fill) err-insufficient-balance)
        
        ;; Transfer tokens from seller to buyer
        (map-set token-balances
          { owner: tx-sender }
          { balance: (- buyer-balance actual-fill) }
        )
        (map-set token-balances
          { owner: (get creator order) }
          { balance: (+ seller-balance actual-fill) }
        )
      )
    )
    
    ;; Update order
    (let
      (
        (new-filled (+ (get filled order) actual-fill))
        (is-complete (>= new-filled (get quantity order)))
      )
      (map-set trade-orders
        { order-id: order-id }
        (merge order { filled: new-filled, active: (not is-complete) })
      )
    )
    
    ;; Record trade
    (let
      (
        (trade-id (+ (var-get total-trades) u1))
        (buyer (if (is-eq (get order-type order) "sell") tx-sender (get creator order)))
        (seller (if (is-eq (get order-type order) "sell") (get creator order) tx-sender))
      )
      (map-set trade-history
        { trade-id: trade-id }
        {
          order-id: order-id,
          buyer: buyer,
          seller: seller,
          quantity: actual-fill,
          price-per-token: (get price-per-token order),
          timestamp: stacks-block-height
        }
      )
      (var-set total-trades trade-id)
    )
    
    (ok actual-fill)
  )
)

;; Cancel a trade order
(define-public (cancel-order (order-id uint))
  (let
    (
      (order (unwrap! (get-trade-order order-id) err-order-not-found))
    )
    (asserts! (is-eq (get creator order) tx-sender) err-unauthorized)
    (asserts! (get active order) err-order-not-found)
    
    (map-set trade-orders
      { order-id: order-id }
      (merge order { active: false })
    )
    
    (ok true)
  )
)

;; Transfer energy tokens
(define-public (transfer-tokens (recipient principal) (amount uint))
  (let
    (
      (sender-balance (get balance (get-token-balance tx-sender)))
      (recipient-balance (get balance (get-token-balance recipient)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    
    (map-set token-balances
      { owner: tx-sender }
      { balance: (- sender-balance amount) }
    )
    (map-set token-balances
      { owner: recipient }
      { balance: (+ recipient-balance amount) }
    )
    
    (ok true)
  )
)

;; Deactivate an installation
(define-public (deactivate-installation (installation-id uint))
  (let
    (
      (installation (unwrap! (get-installation installation-id) err-not-found))
    )
    (asserts! (is-eq (get owner installation) tx-sender) err-unauthorized)
    
    (map-set solar-installations
      { installation-id: installation-id }
      (merge installation { active: false })
    )
    
    (ok true)
  )
)

;; Reactivate an installation
(define-public (reactivate-installation (installation-id uint))
  (let
    (
      (installation (unwrap! (get-installation installation-id) err-not-found))
    )
    (asserts! (is-eq (get owner installation) tx-sender) err-unauthorized)
    
    (map-set solar-installations
      { installation-id: installation-id }
      (merge installation { active: true })
    )
    
    (ok true)
  )
)

;; Admin functions

;; Add authorized verifier (contract owner only)
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set verifiers
      { verifier: verifier }
      { authorized: true, verification-count: u0 }
    )
    
    (ok true)
  )
)

;; Remove verifier (contract owner only)
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set verifiers
      { verifier: verifier }
      { authorized: false, verification-count: u0 }
    )
    
    (ok true)
  )
)

;; Update platform fee (contract owner only)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    
    (var-set platform-fee-rate new-fee)
    (ok true)
  )
)

;; title: sunfi-core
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

