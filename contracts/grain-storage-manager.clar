;; title: grain-storage-manager
;; version: 1.0.0
;; summary: Agricultural platform managing shared grain storage facilities, quality testing, and commodity price hedging
;; description: Manage storage allocations, conduct quality testing, track inventory levels, coordinate hedging, and optimize pricing

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-capacity (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-grade (err u105))
(define-constant err-invalid-quantity (err u106))

;; Grade levels
(define-constant grade-premium u1)
(define-constant grade-standard u2)
(define-constant grade-feed u3)

;; data vars
(define-data-var member-counter uint u0)
(define-data-var quality-test-counter uint u0)
(define-data-var hedge-counter uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var total-facility-capacity uint u100000)
(define-data-var used-capacity uint u0)
(define-data-var current-market-price uint u500)

;; data maps
;; Member storage allocations
(define-map storage-allocations
  { member: principal }
  {
    allocated-capacity: uint,
    used-capacity: uint,
    total-deposits: uint,
    total-withdrawals: uint,
    storage-fees-paid: uint,
    member-since: uint
  }
)

;; Grain inventory
(define-map grain-inventory
  { member: principal, grain-type: (string-ascii 50) }
  {
    quantity: uint,
    quality-grade: uint,
    deposit-block: uint,
    last-test-block: uint,
    moisture-content: uint,
    certified: bool
  }
)

;; Quality tests
(define-map quality-tests
  { test-id: uint }
  {
    member: principal,
    grain-type: (string-ascii 50),
    test-block: uint,
    moisture-content: uint,
    quality-grade: uint,
    contamination-found: bool,
    tested-by: principal,
    notes-hash: (string-ascii 64)
  }
)

;; Hedge positions
(define-map hedge-positions
  { hedge-id: uint }
  {
    member: principal,
    grain-type: (string-ascii 50),
    quantity-hedged: uint,
    hedge-price: uint,
    created-block: uint,
    expiration-block: uint,
    active: bool,
    settled: bool,
    settlement-price: uint
  }
)

;; Price history
(define-map price-history
  { block: uint, grain-type: (string-ascii 50) }
  {
    market-price: uint,
    updated-by: principal
  }
)

;; Transactions
(define-map transactions
  { transaction-id: uint }
  {
    member: principal,
    transaction-type: (string-ascii 20),
    grain-type: (string-ascii 50),
    quantity: uint,
    price-per-unit: uint,
    transaction-block: uint
  }
)

;; public functions

;; Allocate storage space to member
(define-public (allocate-storage (member principal) (capacity uint))
  (let
    (
      (current-allocation (default-to 
        { allocated-capacity: u0, used-capacity: u0, total-deposits: u0, total-withdrawals: u0, storage-fees-paid: u0, member-since: u0 }
        (map-get? storage-allocations { member: member })
      ))
      (new-total-used (+ (- (var-get used-capacity) (get allocated-capacity current-allocation)) capacity))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-total-used (var-get total-facility-capacity)) err-insufficient-capacity)
    
    (map-set storage-allocations
      { member: member }
      (merge current-allocation 
        { 
          allocated-capacity: capacity,
          member-since: (if (is-eq (get member-since current-allocation) u0) block-height (get member-since current-allocation))
        }
      )
    )
    (var-set used-capacity new-total-used)
    (ok true)
  )
)

;; Deposit grain
(define-public (deposit-grain (grain-type (string-ascii 50)) (quantity uint) (quality-grade uint))
  (let
    (
      (allocation (unwrap! (map-get? storage-allocations { member: tx-sender }) err-not-found))
      (current-inventory (default-to 
        { quantity: u0, quality-grade: quality-grade, deposit-block: u0, last-test-block: u0, moisture-content: u0, certified: false }
        (map-get? grain-inventory { member: tx-sender, grain-type: grain-type })
      ))
      (new-used (+ (get used-capacity allocation) quantity))
      (transaction-id (+ (var-get transaction-counter) u1))
    )
    (asserts! (<= quality-grade grade-feed) err-invalid-grade)
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (<= new-used (get allocated-capacity allocation)) err-insufficient-capacity)
    
    (map-set storage-allocations
      { member: tx-sender }
      (merge allocation 
        { 
          used-capacity: new-used,
          total-deposits: (+ (get total-deposits allocation) quantity)
        }
      )
    )
    
    (map-set grain-inventory
      { member: tx-sender, grain-type: grain-type }
      {
        quantity: (+ (get quantity current-inventory) quantity),
        quality-grade: quality-grade,
        deposit-block: block-height,
        last-test-block: (get last-test-block current-inventory),
        moisture-content: (get moisture-content current-inventory),
        certified: false
      }
    )
    
    (map-set transactions
      { transaction-id: transaction-id }
      {
        member: tx-sender,
        transaction-type: "deposit",
        grain-type: grain-type,
        quantity: quantity,
        price-per-unit: (var-get current-market-price),
        transaction-block: block-height
      }
    )
    (var-set transaction-counter transaction-id)
    (ok transaction-id)
  )
)

;; Withdraw grain
(define-public (withdraw-grain (grain-type (string-ascii 50)) (quantity uint))
  (let
    (
      (allocation (unwrap! (map-get? storage-allocations { member: tx-sender }) err-not-found))
      (inventory (unwrap! (map-get? grain-inventory { member: tx-sender, grain-type: grain-type }) err-not-found))
      (transaction-id (+ (var-get transaction-counter) u1))
    )
    (asserts! (>= (get quantity inventory) quantity) err-insufficient-balance)
    (asserts! (> quantity u0) err-invalid-quantity)
    
    (map-set storage-allocations
      { member: tx-sender }
      (merge allocation 
        { 
          used-capacity: (- (get used-capacity allocation) quantity),
          total-withdrawals: (+ (get total-withdrawals allocation) quantity)
        }
      )
    )
    
    (map-set grain-inventory
      { member: tx-sender, grain-type: grain-type }
      (merge inventory { quantity: (- (get quantity inventory) quantity) })
    )
    
    (map-set transactions
      { transaction-id: transaction-id }
      {
        member: tx-sender,
        transaction-type: "withdrawal",
        grain-type: grain-type,
        quantity: quantity,
        price-per-unit: (var-get current-market-price),
        transaction-block: block-height
      }
    )
    (var-set transaction-counter transaction-id)
    (ok transaction-id)
  )
)

;; Record quality test
(define-public (record-quality-test 
  (member principal) 
  (grain-type (string-ascii 50)) 
  (moisture-content uint) 
  (quality-grade uint) 
  (contamination-found bool) 
  (notes-hash (string-ascii 64)))
  (let
    (
      (test-id (+ (var-get quality-test-counter) u1))
      (inventory (unwrap! (map-get? grain-inventory { member: member, grain-type: grain-type }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= quality-grade grade-feed) err-invalid-grade)
    
    (map-set quality-tests
      { test-id: test-id }
      {
        member: member,
        grain-type: grain-type,
        test-block: block-height,
        moisture-content: moisture-content,
        quality-grade: quality-grade,
        contamination-found: contamination-found,
        tested-by: tx-sender,
        notes-hash: notes-hash
      }
    )
    
    (map-set grain-inventory
      { member: member, grain-type: grain-type }
      (merge inventory 
        { 
          quality-grade: quality-grade,
          moisture-content: moisture-content,
          last-test-block: block-height,
          certified: (and (not contamination-found) (<= moisture-content u14))
        }
      )
    )
    
    (var-set quality-test-counter test-id)
    (ok test-id)
  )
)

;; Create hedge position
(define-public (create-hedge-position (grain-type (string-ascii 50)) (quantity uint) (hedge-price uint) (expiration-block uint))
  (let
    (
      (hedge-id (+ (var-get hedge-counter) u1))
      (inventory (unwrap! (map-get? grain-inventory { member: tx-sender, grain-type: grain-type }) err-not-found))
    )
    (asserts! (<= quantity (get quantity inventory)) err-insufficient-balance)
    (asserts! (> expiration-block block-height) err-invalid-quantity)
    
    (map-set hedge-positions
      { hedge-id: hedge-id }
      {
        member: tx-sender,
        grain-type: grain-type,
        quantity-hedged: quantity,
        hedge-price: hedge-price,
        created-block: block-height,
        expiration-block: expiration-block,
        active: true,
        settled: false,
        settlement-price: u0
      }
    )
    (var-set hedge-counter hedge-id)
    (ok hedge-id)
  )
)

;; Settle hedge position
(define-public (settle-hedge (hedge-id uint))
  (let
    (
      (hedge (unwrap! (map-get? hedge-positions { hedge-id: hedge-id }) err-not-found))
      (market-price (var-get current-market-price))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get member hedge))) err-unauthorized)
    (asserts! (get active hedge) err-not-found)
    (asserts! (>= block-height (get expiration-block hedge)) err-invalid-quantity)
    
    (map-set hedge-positions
      { hedge-id: hedge-id }
      (merge hedge 
        { 
          active: false,
          settled: true,
          settlement-price: market-price
        }
      )
    )
    (ok market-price)
  )
)

;; Update market price
(define-public (update-market-price (grain-type (string-ascii 50)) (new-price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set current-market-price new-price)
    (map-set price-history
      { block: block-height, grain-type: grain-type }
      {
        market-price: new-price,
        updated-by: tx-sender
      }
    )
    (ok true)
  )
)

;; read only functions

(define-read-only (get-storage-allocation (member principal))
  (ok (map-get? storage-allocations { member: member }))
)

(define-read-only (get-inventory-level (member principal) (grain-type (string-ascii 50)))
  (ok (map-get? grain-inventory { member: member, grain-type: grain-type }))
)

(define-read-only (get-quality-test (test-id uint))
  (ok (map-get? quality-tests { test-id: test-id }))
)

(define-read-only (get-hedge-position (hedge-id uint))
  (ok (map-get? hedge-positions { hedge-id: hedge-id }))
)

(define-read-only (get-transaction (transaction-id uint))
  (ok (map-get? transactions { transaction-id: transaction-id }))
)

(define-read-only (get-current-market-price)
  (ok (var-get current-market-price))
)

(define-read-only (get-facility-capacity)
  (ok { 
    total-capacity: (var-get total-facility-capacity),
    used-capacity: (var-get used-capacity),
    available-capacity: (- (var-get total-facility-capacity) (var-get used-capacity))
  })
)

(define-read-only (get-counters)
  (ok {
    members: (var-get member-counter),
    quality-tests: (var-get quality-test-counter),
    hedges: (var-get hedge-counter),
    transactions: (var-get transaction-counter)
  })
)

