;; MyHealth - Tokenized Health Data Ownership Marketplace
;; A decentralized platform for users to monetize their health data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-invalid-duration (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-access-expired (err u107))
(define-constant err-request-not-pending (err u108))
(define-constant err-already-approved (err u109))
(define-constant err-insufficient-balance (err u110))
(define-constant err-contract-paused (err u111))
(define-constant err-invalid-category (err u112))

;; Data Categories
(define-constant category-medical-records u1)
(define-constant category-genomic-data u2)
(define-constant category-wearable-data u3)
(define-constant category-lab-results u4)
(define-constant category-imaging-data u5)
(define-constant category-prescription-history u6)
(define-constant category-mental-health u7)
(define-constant category-other u8)

;; Platform configuration
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var contract-paused bool false)
(define-data-var total-data-owners uint u0)
(define-data-var total-access-requests uint u0)
(define-data-var total-revenue uint u0)

;; Data Owner Profile
(define-map data-owners
  principal
  {
    registered-at: uint,
    data-categories: (list 10 uint),
    price-per-access: uint,
    total-earnings: uint,
    active-grants: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Data Owner Earnings Balance
(define-map owner-balances
  principal
  uint
)

;; Access Requests
(define-map access-requests
  uint
  {
    requester: principal,
    data-owner: principal,
    categories: (list 10 uint),
    requested-duration: uint,
    offered-price: uint,
    request-time: uint,
    status: (string-ascii 20)
  }
)

;; Active Access Grants
(define-map access-grants
  { requester: principal, data-owner: principal }
  {
    grant-id: uint,
    categories: (list 10 uint),
    granted-at: uint,
    expires-at: uint,
    amount-paid: uint,
    is-active: bool
  }
)

;; Access history tracking
(define-map access-history
  uint
  {
    requester: principal,
    data-owner: principal,
    amount: uint,
    timestamp: uint,
    duration: uint
  }
)

;; Consumer reputation
(define-map consumer-reputation
  principal
  {
    total-requests: uint,
    approved-requests: uint,
    total-spent: uint,
    reputation-score: uint
  }
)

;; Request ID counter
(define-data-var request-id-nonce uint u0)
(define-data-var grant-id-nonce uint u0)
(define-data-var history-id-nonce uint u0)

;; Private helper functions

(define-private (is-valid-category (category uint))
  (and 
    (>= category category-medical-records)
    (<= category category-other)
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-owner-payment (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Read-only functions

(define-read-only (get-data-owner (owner principal))
  (map-get? data-owners owner)
)

(define-read-only (get-owner-balance (owner principal))
  (default-to u0 (map-get? owner-balances owner))
)

(define-read-only (get-access-request (request-id uint))
  (map-get? access-requests request-id)
)

(define-read-only (get-access-grant (requester principal) (data-owner principal))
  (map-get? access-grants { requester: requester, data-owner: data-owner })
)

(define-read-only (get-consumer-reputation (consumer principal))
  (map-get? consumer-reputation consumer)
)

(define-read-only (get-platform-fee-percentage)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-platform-stats)
  (ok {
    total-owners: (var-get total-data-owners),
    total-requests: (var-get total-access-requests),
    total-revenue: (var-get total-revenue),
    platform-fee: (var-get platform-fee-percentage),
    is-paused: (var-get contract-paused)
  })
)

(define-read-only (has-active-access (requester principal) (data-owner principal) (current-height uint))
  (match (map-get? access-grants { requester: requester, data-owner: data-owner })
    grant (and 
      (get is-active grant)
      (> (get expires-at grant) current-height)
    )
    false
  )
)

;; Public functions

;; Register as a data owner
(define-public (register-data-owner (categories (list 10 uint)) (price uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? data-owners caller)) err-already-exists)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set data-owners caller {
      registered-at: stacks-block-height,
      data-categories: categories,
      price-per-access: price,
      total-earnings: u0,
      active-grants: u0,
      reputation-score: u100,
      is-active: true
    })
    
    (map-set owner-balances caller u0)
    (var-set total-data-owners (+ (var-get total-data-owners) u1))
    
    (ok true)
  )
)

;; Update data owner profile
(define-public (update-data-owner (categories (list 10 uint)) (price uint) (is-active bool))
  (let
    (
      (caller tx-sender)
      (owner-data (unwrap! (map-get? data-owners caller) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set data-owners caller (merge owner-data {
      data-categories: categories,
      price-per-access: price,
      is-active: is-active
    }))
    
    (ok true)
  )
)

;; Request access to health data
(define-public (request-data-access 
    (data-owner principal) 
    (categories (list 10 uint)) 
    (duration uint)
  )
  (let
    (
      (caller tx-sender)
      (request-id (var-get request-id-nonce))
      (owner-data (unwrap! (map-get? data-owners data-owner) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active owner-data) err-not-found)
    (asserts! (> duration u0) err-invalid-duration)
    (asserts! (not (is-eq caller data-owner)) err-unauthorized)
    
    (map-set access-requests request-id {
      requester: caller,
      data-owner: data-owner,
      categories: categories,
      requested-duration: duration,
      offered-price: (get price-per-access owner-data),
      request-time: stacks-block-height,
      status: "pending"
    })
    
    ;; Update consumer reputation
    (match (map-get? consumer-reputation caller)
      existing-rep (map-set consumer-reputation caller (merge existing-rep {
        total-requests: (+ (get total-requests existing-rep) u1)
      }))
      (map-set consumer-reputation caller {
        total-requests: u1,
        approved-requests: u0,
        total-spent: u0,
        reputation-score: u100
      })
    )
    
    (var-set request-id-nonce (+ request-id u1))
    (var-set total-access-requests (+ (var-get total-access-requests) u1))
    
    (ok request-id)
  )
)

;; Approve access request and process payment
(define-public (approve-access-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (request (unwrap! (map-get? access-requests request-id) err-not-found))
      (requester (get requester request))
      (data-owner (get data-owner request))
      (price (get offered-price request))
      (duration (get requested-duration request))
      (owner-data (unwrap! (map-get? data-owners data-owner) err-not-found))
      (platform-fee (calculate-platform-fee price))
      (owner-payment (calculate-owner-payment price))
      (grant-id (var-get grant-id-nonce))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq caller data-owner) err-unauthorized)
    (asserts! (is-eq (get status request) "pending") err-request-not-pending)
    
    ;; Transfer payment from requester to contract
    (try! (stx-transfer? price requester (as-contract tx-sender)))
    
    ;; Update owner balance
    (let
      (
        (current-balance (get-owner-balance data-owner))
      )
      (map-set owner-balances data-owner (+ current-balance owner-payment))
    )
    
    ;; Update request status
    (map-set access-requests request-id (merge request {
      status: "approved"
    }))
    
    ;; Create access grant
    (map-set access-grants 
      { requester: requester, data-owner: data-owner }
      {
        grant-id: grant-id,
        categories: (get categories request),
        granted-at: stacks-block-height,
        expires-at: (+ stacks-block-height duration),
        amount-paid: price,
        is-active: true
      }
    )
    
    ;; Record in history
    (let
      (
        (history-id (var-get history-id-nonce))
      )
      (map-set access-history history-id {
        requester: requester,
        data-owner: data-owner,
        amount: price,
        timestamp: stacks-block-height,
        duration: duration
      })
      (var-set history-id-nonce (+ history-id u1))
    )
    
    ;; Update owner stats
    (map-set data-owners data-owner (merge owner-data {
      total-earnings: (+ (get total-earnings owner-data) owner-payment),
      active-grants: (+ (get active-grants owner-data) u1)
    }))
    
    ;; Update consumer reputation
    (match (map-get? consumer-reputation requester)
      existing-rep (map-set consumer-reputation requester (merge existing-rep {
        approved-requests: (+ (get approved-requests existing-rep) u1),
        total-spent: (+ (get total-spent existing-rep) price)
      }))
      true
    )
    
    (var-set grant-id-nonce (+ grant-id u1))
    (var-set total-revenue (+ (var-get total-revenue) price))
    
    (ok grant-id)
  )
)

;; Deny access request
(define-public (deny-access-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (request (unwrap! (map-get? access-requests request-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq caller (get data-owner request)) err-unauthorized)
    (asserts! (is-eq (get status request) "pending") err-request-not-pending)
    
    (map-set access-requests request-id (merge request {
      status: "denied"
    }))
    
    (ok true)
  )
)

;; Revoke active access grant
(define-public (revoke-access (requester principal))
  (let
    (
      (caller tx-sender)
      (grant (unwrap! (map-get? access-grants { requester: requester, data-owner: caller }) err-not-found))
      (owner-data (unwrap! (map-get? data-owners caller) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active grant) err-not-found)
    
    (map-set access-grants 
      { requester: requester, data-owner: caller }
      (merge grant { is-active: false })
    )
    
    (map-set data-owners caller (merge owner-data {
      active-grants: (if (> (get active-grants owner-data) u0)
        (- (get active-grants owner-data) u1)
        u0
      )
    }))
    
    (ok true)
  )
)

;; Withdraw earnings
(define-public (withdraw-earnings (amount uint))
  (let
    (
      (caller tx-sender)
      (current-balance (get-owner-balance caller))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-some (map-get? data-owners caller)) err-not-found)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    
    ;; Transfer from contract to owner
    (try! (as-contract (stx-transfer? amount tx-sender caller)))
    
    ;; Update balance
    (map-set owner-balances caller (- current-balance amount))
    
    (ok true)
  )
)

;; Admin functions

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-price) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (withdraw-platform-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (ok true)
  )
)

;; title: health-data-marketplace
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

