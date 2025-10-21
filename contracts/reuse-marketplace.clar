;; ReUse Marketplace - Circular Economy Smart Contract
;; A decentralized marketplace for trading used industrial components
;; Promotes circular economy principles through secure component trading

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_COMPONENT_NOT_FOUND (err u101))
(define-constant ERR_COMPONENT_NOT_AVAILABLE (err u102))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u103))
(define-constant ERR_ALREADY_RATED (err u104))
(define-constant ERR_INVALID_RATING (err u105))
(define-constant ERR_TRANSACTION_NOT_FOUND (err u106))
(define-constant ERR_ESCROW_NOT_ACTIVE (err u107))
(define-constant ERR_NOT_BUYER_OR_SELLER (err u108))
(define-constant ERR_DISPUTE_WINDOW_CLOSED (err u109))
(define-constant ERR_INVALID_CONDITION (err u110))

(define-constant MARKETPLACE_FEE_RATE u250) ;; 2.5% in basis points
(define-constant ESCROW_TIMEOUT_BLOCKS u4320) ;; ~30 days at 10min blocks
(define-constant DISPUTE_WINDOW_BLOCKS u1440) ;; ~10 days
(define-constant MAX_RATING u5)
(define-constant MIN_CONDITION u1)
(define-constant MAX_CONDITION u100)

;; Data Variables
(define-data-var component-id-nonce uint u0)
(define-data-var transaction-id-nonce uint u0)
(define-data-var total-components uint u0)
(define-data-var total-transactions uint u0)
(define-data-var marketplace-balance uint u0)

;; Data Maps

;; Component storage with comprehensive details
(define-map Components
  { component-id: uint }
  {
    seller: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    price: uint,
    condition: uint, ;; 1-100 scale
    is-available: bool,
    listed-at-block: uint,
    specifications: (string-ascii 300),
    location: (string-ascii 100),
    image-hash: (optional (string-ascii 64)),
    certification: (optional (string-ascii 100)),
    maintenance-history: (string-ascii 200)
  }
)

;; User profiles with ratings and transaction history
(define-map Users
  { user: principal }
  {
    total-sales: uint,
    total-purchases: uint,
    rating-sum: uint,
    rating-count: uint,
    joined-at-block: uint,
    is-verified: bool,
    reputation-score: uint
  }
)

;; Transaction tracking with escrow functionality
(define-map Transactions
  { transaction-id: uint }
  {
    component-id: uint,
    seller: principal,
    buyer: principal,
    price: uint,
    fee: uint,
    created-at-block: uint,
    status: (string-ascii 20), ;; pending, completed, disputed, cancelled
    escrow-amount: uint,
    dispute-raised-at: (optional uint),
    completed-at: (optional uint)
  }
)

;; Component ratings and reviews
(define-map ComponentRatings
  { component-id: uint, rater: principal }
  {
    rating: uint,
    review: (string-ascii 300),
    transaction-id: uint,
    rated-at-block: uint
  }
)

;; Track user ratings given to other users
(define-map UserRatings
  { rated-user: principal, rater: principal }
  {
    rating: uint,
    transaction-id: uint,
    rated-at-block: uint
  }
)

;; Category tracking for search functionality  
(define-map CategoryStats
  { category: (string-ascii 50) }
  {
    total-components: uint,
    active-components: uint,
    total-volume: uint,
    average-price: uint
  }
)

;; Escrow holdings for secure transactions
(define-map EscrowHoldings
  { transaction-id: uint }
  {
    amount: uint,
    released: bool,
    release-block: (optional uint)
  }
)

;; Public Functions

;; Initialize user profile when first interacting
(define-public (initialize-user)
  (let (
    (user tx-sender)
    (existing-user (map-get? Users { user: user }))
  )
    (if (is-none existing-user)
      (begin
        (map-set Users
          { user: user }
          {
            total-sales: u0,
            total-purchases: u0,
            rating-sum: u0,
            rating-count: u0,
            joined-at-block: stacks-block-height,
            is-verified: false,
            reputation-score: u100 ;; Starting reputation
          }
        )
        (ok true)
      )
      (ok false)
    )
  )
)

;; List a new component for sale
(define-public (list-component 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (price uint)
  (condition uint)
  (specifications (string-ascii 300))
  (location (string-ascii 100))
  (image-hash (optional (string-ascii 64)))
  (certification (optional (string-ascii 100)))
  (maintenance-history (string-ascii 200))
)
  (let (
    (component-id (+ (var-get component-id-nonce) u1))
    (seller tx-sender)
  )
    (asserts! (and (>= condition MIN_CONDITION) (<= condition MAX_CONDITION)) ERR_INVALID_CONDITION)
    (asserts! (> price u0) ERR_INSUFFICIENT_PAYMENT)
    
    ;; Initialize user if needed
    (unwrap! (initialize-user) ERR_NOT_AUTHORIZED)
    
    ;; Create component listing
    (map-set Components
      { component-id: component-id }
      {
        seller: seller,
        name: name,
        description: description,
        category: category,
        price: price,
        condition: condition,
        is-available: true,
        listed-at-block: stacks-block-height,
        specifications: specifications,
        location: location,
        image-hash: image-hash,
        certification: certification,
        maintenance-history: maintenance-history
      }
    )
    
    ;; Update counters
    (var-set component-id-nonce component-id)
    (var-set total-components (+ (var-get total-components) u1))
    
    ;; Update category stats
    (update-category-stats category price true)
    
    (ok component-id)
  )
)

;; Purchase a component with escrow protection
(define-public (buy-component (component-id uint))
  (let (
    (component (unwrap! (map-get? Components { component-id: component-id }) ERR_COMPONENT_NOT_FOUND))
    (buyer tx-sender)
    (seller (get seller component))
    (price (get price component))
    (fee (/ (* price MARKETPLACE_FEE_RATE) u10000))
    (total-cost (+ price fee))
    (transaction-id (+ (var-get transaction-id-nonce) u1))
  )
    (asserts! (get is-available component) ERR_COMPONENT_NOT_AVAILABLE)
    (asserts! (not (is-eq buyer seller)) ERR_NOT_AUTHORIZED)
    
    ;; Transfer payment to escrow
    (try! (stx-transfer? total-cost buyer (as-contract tx-sender)))
    
    ;; Initialize buyer if needed
    (unwrap! (initialize-user) ERR_NOT_AUTHORIZED)
    
    ;; Mark component as unavailable
    (map-set Components
      { component-id: component-id }
      (merge component { is-available: false })
    )
    
    ;; Create transaction record
    (map-set Transactions
      { transaction-id: transaction-id }
      {
        component-id: component-id,
        seller: seller,
        buyer: buyer,
        price: price,
        fee: fee,
        created-at-block: stacks-block-height,
        status: "pending",
        escrow-amount: total-cost,
        dispute-raised-at: none,
        completed-at: none
      }
    )
    
    ;; Create escrow holding
    (map-set EscrowHoldings
      { transaction-id: transaction-id }
      {
        amount: total-cost,
        released: false,
        release-block: none
      }
    )
    
    ;; Update counters
    (var-set transaction-id-nonce transaction-id)
    (var-set total-transactions (+ (var-get total-transactions) u1))
    
    (ok transaction-id)
  )
)

;; Confirm receipt and release escrow funds
(define-public (confirm-receipt (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? Transactions { transaction-id: transaction-id }) ERR_TRANSACTION_NOT_FOUND))
    (escrow (unwrap! (map-get? EscrowHoldings { transaction-id: transaction-id }) ERR_ESCROW_NOT_ACTIVE))
    (buyer (get buyer transaction))
    (seller (get seller transaction))
    (price (get price transaction))
    (fee (get fee transaction))
  )
    (asserts! (is-eq tx-sender buyer) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status transaction) "pending") ERR_ESCROW_NOT_ACTIVE)
    (asserts! (not (get released escrow)) ERR_ESCROW_NOT_ACTIVE)
    
    ;; Release funds to seller
    (try! (as-contract (stx-transfer? price tx-sender seller)))
    
    ;; Transfer fee to marketplace
    (var-set marketplace-balance (+ (var-get marketplace-balance) fee))
    
    ;; Update transaction status
    (map-set Transactions
      { transaction-id: transaction-id }
      (merge transaction {
        status: "completed",
        completed-at: (some stacks-block-height)
      })
    )
    
    ;; Update escrow status
    (map-set EscrowHoldings
      { transaction-id: transaction-id }
      (merge escrow {
        released: true,
        release-block: (some stacks-block-height)
      })
    )
    
    ;; Update user stats
    (update-user-transaction-stats seller buyer)
    
    (ok true)
  )
)

;; Rate a component after purchase
(define-public (rate-component 
  (component-id uint)
  (rating uint)
  (review (string-ascii 300))
  (transaction-id uint)
)
  (let (
    (rater tx-sender)
    (transaction (unwrap! (map-get? Transactions { transaction-id: transaction-id }) ERR_TRANSACTION_NOT_FOUND))
    (existing-rating (map-get? ComponentRatings { component-id: component-id, rater: rater }))
  )
    (asserts! (and (>= rating u1) (<= rating MAX_RATING)) ERR_INVALID_RATING)
    (asserts! (is-eq (get buyer transaction) rater) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get component-id transaction) component-id) ERR_COMPONENT_NOT_FOUND)
    (asserts! (is-eq (get status transaction) "completed") ERR_ESCROW_NOT_ACTIVE)
    (asserts! (is-none existing-rating) ERR_ALREADY_RATED)
    
    ;; Add component rating
    (map-set ComponentRatings
      { component-id: component-id, rater: rater }
      {
        rating: rating,
        review: review,
        transaction-id: transaction-id,
        rated-at-block: stacks-block-height
      }
    )
    
    ;; Update seller rating
    (update-seller-rating (get seller transaction) rating transaction-id)
    
    (ok true)
  )
)

;; Update component availability and price
(define-public (update-component 
  (component-id uint)
  (new-price (optional uint))
  (new-availability (optional bool))
  (new-description (optional (string-ascii 500)))
)
  (let (
    (component (unwrap! (map-get? Components { component-id: component-id }) ERR_COMPONENT_NOT_FOUND))
    (seller (get seller component))
  )
    (asserts! (is-eq tx-sender seller) ERR_NOT_AUTHORIZED)
    
    ;; Update component with new values
    (map-set Components
      { component-id: component-id }
      (merge component {
        price: (default-to (get price component) new-price),
        is-available: (default-to (get is-available component) new-availability),
        description: (default-to (get description component) new-description)
      })
    )
    
    (ok true)
  )
)

;; Raise a dispute for a transaction
(define-public (raise-dispute (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? Transactions { transaction-id: transaction-id }) ERR_TRANSACTION_NOT_FOUND))
    (buyer (get buyer transaction))
    (created-at (get created-at-block transaction))
  )
    (asserts! (is-eq tx-sender buyer) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status transaction) "pending") ERR_ESCROW_NOT_ACTIVE)
    (asserts! (< (- stacks-block-height created-at) DISPUTE_WINDOW_BLOCKS) ERR_DISPUTE_WINDOW_CLOSED)
    
    ;; Update transaction with dispute
    (map-set Transactions
      { transaction-id: transaction-id }
      (merge transaction {
        status: "disputed",
        dispute-raised-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get component details
(define-read-only (get-component (component-id uint))
  (map-get? Components { component-id: component-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? Users { user: user })
)

;; Get transaction details
(define-read-only (get-transaction (transaction-id uint))
  (map-get? Transactions { transaction-id: transaction-id })
)

;; Calculate user average rating
(define-read-only (get-user-rating (user principal))
  (let (
    (profile (map-get? Users { user: user }))
  )
    (match profile
      user-data 
      (if (> (get rating-count user-data) u0)
        (some (/ (get rating-sum user-data) (get rating-count user-data)))
        none
      )
      none
    )
  )
)

;; Get marketplace statistics
(define-read-only (get-marketplace-stats)
  {
    total-components: (var-get total-components),
    total-transactions: (var-get total-transactions),
    marketplace-balance: (var-get marketplace-balance)
  }
)

;; Get component rating
(define-read-only (get-component-rating (component-id uint) (rater principal))
  (map-get? ComponentRatings { component-id: component-id, rater: rater })
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? CategoryStats { category: category })
)

;; Check if component is available
(define-read-only (is-component-available (component-id uint))
  (match (map-get? Components { component-id: component-id })
    component (get is-available component)
    false
  )
)

;; Get current component and transaction counters
(define-read-only (get-counters)
  {
    component-id-nonce: (var-get component-id-nonce),
    transaction-id-nonce: (var-get transaction-id-nonce)
  }
)

;; Private Functions

;; Update category statistics
(define-private (update-category-stats (category (string-ascii 50)) (price uint) (is-new bool))
  (let (
    (stats (default-to 
      { total-components: u0, active-components: u0, total-volume: u0, average-price: u0 }
      (map-get? CategoryStats { category: category })
    ))
  )
    (map-set CategoryStats
      { category: category }
      {
        total-components: (+ (get total-components stats) (if is-new u1 u0)),
        active-components: (+ (get active-components stats) u1),
        total-volume: (+ (get total-volume stats) price),
        average-price: (if (> (get total-components stats) u0)
          (/ (+ (get total-volume stats) price) (+ (get total-components stats) u1))
          price
        )
      }
    )
  )
)

;; Update user transaction statistics
(define-private (update-user-transaction-stats (seller principal) (buyer principal))
  (let (
    (seller-profile (unwrap-panic (map-get? Users { user: seller })))
    (buyer-profile (unwrap-panic (map-get? Users { user: buyer })))
  )
    ;; Update seller stats
    (map-set Users
      { user: seller }
      (merge seller-profile {
        total-sales: (+ (get total-sales seller-profile) u1)
      })
    )
    ;; Update buyer stats
    (map-set Users
      { user: buyer }
      (merge buyer-profile {
        total-purchases: (+ (get total-purchases buyer-profile) u1)
      })
    )
  )
)

;; Update seller rating after component rating
(define-private (update-seller-rating (seller principal) (rating uint) (transaction-id uint))
  (let (
    (seller-profile (unwrap-panic (map-get? Users { user: seller })))
    (new-rating-sum (+ (get rating-sum seller-profile) rating))
    (new-rating-count (+ (get rating-count seller-profile) u1))
  )
    (map-set Users
      { user: seller }
      (merge seller-profile {
        rating-sum: new-rating-sum,
        rating-count: new-rating-count,
        reputation-score: (calculate-reputation-score new-rating-sum new-rating-count (get total-sales seller-profile))
      })
    )
  )
)

;; Helper function for minimum of two values
(define-private (min-uint (a uint) (b uint))
  (if (< a b) a b)
)

;; Calculate reputation score based on ratings and transaction volume
(define-private (calculate-reputation-score (rating-sum uint) (rating-count uint) (total-sales uint))
  (if (> rating-count u0)
    (let (
      (avg-rating (/ rating-sum rating-count))
      (volume-bonus (min-uint u50 (/ total-sales u2))) ;; Bonus for transaction volume, capped at 50
      (base-score (+ (* avg-rating u20) volume-bonus u100)) ;; Base + rating + volume bonus
    )
      (min-uint u1000 base-score) ;; Cap at 1000
    )
    u100 ;; Default reputation score
  )
)

