;; title: vegetable-rot-inevitability-predictor
;; version: 1.0.0
;; summary: Estimates when optimistic produce purchases become compost
;; description: Tracks produce purchases, predicts decay, and monitors consumption patterns

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-invalid-purchase (err u201))
(define-constant err-not-found (err u202))
(define-constant err-already-consumed (err u203))
(define-constant err-already-wasted (err u204))
(define-constant err-invalid-quantity (err u205))

;; Decay rates in blocks (approximate days)
(define-constant leafy-greens-lifespan u7)
(define-constant soft-vegetables-lifespan u10)
(define-constant root-vegetables-lifespan u21)
(define-constant default-lifespan u14)

;; Optimism penalty multiplier
(define-constant optimism-penalty-rate u70)

;; data vars
(define-data-var total-purchases uint u0)
(define-data-var total-consumed uint u0)
(define-data-var total-wasted uint u0)
(define-data-var global-waste-rate uint u0)

;; data maps
(define-map produce-purchases
  { purchase-id: uint }
  {
    owner: principal,
    item-name: (string-ascii 50),
    purchase-block: uint,
    quantity-grams: uint,
    estimated-rot-block: uint,
    actual-consumption-block: (optional uint),
    status: (string-ascii 20)
  }
)

(define-map user-purchases
  { owner: principal, index: uint }
  { purchase-id: uint }
)

(define-map user-purchase-counter
  { owner: principal }
  { count: uint }
)

(define-map global-purchase-counter
  { counter-id: uint }
  { count: uint }
)

(define-map user-stats
  { owner: principal }
  {
    total-purchases: uint,
    total-consumed: uint,
    total-wasted: uint,
    consumption-rate: uint,
    waste-rate: uint,
    optimism-score: uint
  }
)

(define-map produce-stats
  { item-name: (string-ascii 50) }
  {
    total-purchased: uint,
    total-consumed: uint,
    total-wasted: uint,
    avg-days-to-consumption: uint,
    consumption-rate: uint
  }
)

;; public functions

(define-public (record-produce-purchase (item-name (string-ascii 50)) (quantity-grams uint))
  (let
    (
      (caller tx-sender)
      (current-block burn-block-height)
      (purchase-id (get-next-purchase-id))
      (lifespan (get-produce-lifespan item-name))
      (adjusted-lifespan (/ (* lifespan optimism-penalty-rate) u100))
      (estimated-rot (+ current-block adjusted-lifespan))
    )
    (asserts! (> quantity-grams u0) err-invalid-quantity)
    
    (map-set produce-purchases
      { purchase-id: purchase-id }
      {
        owner: caller,
        item-name: item-name,
        purchase-block: current-block,
        quantity-grams: quantity-grams,
        estimated-rot-block: estimated-rot,
        actual-consumption-block: none,
        status: "active"
      }
    )
    
    (let
      (
        (user-index (get-user-purchase-count caller))
      )
      (map-set user-purchases
        { owner: caller, index: user-index }
        { purchase-id: purchase-id }
      )
      (increment-user-purchase-count caller)
    )
    
    (match (map-get? user-stats { owner: caller })
      existing-stats
        (map-set user-stats
          { owner: caller }
          (merge existing-stats { 
            total-purchases: (+ (get total-purchases existing-stats) u1)
          })
        )
      (map-set user-stats
        { owner: caller }
        {
          total-purchases: u1,
          total-consumed: u0,
          total-wasted: u0,
          consumption-rate: u0,
          waste-rate: u0,
          optimism-score: u100
        }
      )
    )
    
    (match (map-get? produce-stats { item-name: item-name })
      existing-produce
        (map-set produce-stats
          { item-name: item-name }
          (merge existing-produce {
            total-purchased: (+ (get total-purchased existing-produce) u1)
          })
        )
      (map-set produce-stats
        { item-name: item-name }
        {
          total-purchased: u1,
          total-consumed: u0,
          total-wasted: u0,
          avg-days-to-consumption: u0,
          consumption-rate: u0
        }
      )
    )
    
    (var-set total-purchases (+ (var-get total-purchases) u1))
    
    (ok { purchase-id: purchase-id, estimated-rot-block: estimated-rot })
  )
)

(define-public (mark-consumed (purchase-id uint))
  (let
    (
      (caller tx-sender)
      (purchase (unwrap! (map-get? produce-purchases { purchase-id: purchase-id }) err-not-found))
      (current-block burn-block-height)
      (purchase-block (get purchase-block purchase))
      (days-to-consumption (- current-block purchase-block))
      (item-name (get item-name purchase))
    )
    (asserts! (is-eq (get owner purchase) caller) err-unauthorized)
    (asserts! (is-eq (get status purchase) "active") err-already-consumed)
    
    (map-set produce-purchases
      { purchase-id: purchase-id }
      (merge purchase {
        actual-consumption-block: (some current-block),
        status: "consumed"
      })
    )
    
    (let
      (
        (stats (unwrap! (map-get? user-stats { owner: caller }) err-not-found))
        (new-consumed (+ (get total-consumed stats) u1))
        (total (get total-purchases stats))
        (new-consumption-rate (/ (* new-consumed u100) total))
        (new-waste-rate (/ (* (get total-wasted stats) u100) total))
        (new-optimism (calculate-optimism-score new-consumption-rate))
      )
      (map-set user-stats
        { owner: caller }
        {
          total-purchases: total,
          total-consumed: new-consumed,
          total-wasted: (get total-wasted stats),
          consumption-rate: new-consumption-rate,
          waste-rate: new-waste-rate,
          optimism-score: new-optimism
        }
      )
    )
    
    (match (map-get? produce-stats { item-name: item-name })
      existing-produce
        (let
          (
            (new-consumed-count (+ (get total-consumed existing-produce) u1))
            (current-avg (get avg-days-to-consumption existing-produce))
            (new-avg (if (is-eq current-avg u0)
                        days-to-consumption
                        (/ (+ (* current-avg (get total-consumed existing-produce)) days-to-consumption) new-consumed-count)))
            (total-produce (get total-purchased existing-produce))
            (new-rate (/ (* new-consumed-count u100) total-produce))
          )
          (map-set produce-stats
            { item-name: item-name }
            {
              total-purchased: total-produce,
              total-consumed: new-consumed-count,
              total-wasted: (get total-wasted existing-produce),
              avg-days-to-consumption: new-avg,
              consumption-rate: new-rate
            }
          )
        )
      true
    )
    
    (var-set total-consumed (+ (var-get total-consumed) u1))
    
    (ok true)
  )
)

(define-public (mark-wasted (purchase-id uint))
  (let
    (
      (caller tx-sender)
      (purchase (unwrap! (map-get? produce-purchases { purchase-id: purchase-id }) err-not-found))
      (item-name (get item-name purchase))
    )
    (asserts! (is-eq (get owner purchase) caller) err-unauthorized)
    (asserts! (is-eq (get status purchase) "active") err-already-wasted)
    
    (map-set produce-purchases
      { purchase-id: purchase-id }
      (merge purchase { status: "wasted" })
    )
    
    (let
      (
        (stats (unwrap! (map-get? user-stats { owner: caller }) err-not-found))
        (new-wasted (+ (get total-wasted stats) u1))
        (total (get total-purchases stats))
        (new-waste-rate (/ (* new-wasted u100) total))
        (new-consumption-rate (/ (* (get total-consumed stats) u100) total))
        (new-optimism (calculate-optimism-score new-consumption-rate))
      )
      (map-set user-stats
        { owner: caller }
        {
          total-purchases: total,
          total-consumed: (get total-consumed stats),
          total-wasted: new-wasted,
          consumption-rate: new-consumption-rate,
          waste-rate: new-waste-rate,
          optimism-score: new-optimism
        }
      )
    )
    
    (match (map-get? produce-stats { item-name: item-name })
      existing-produce
        (let
          (
            (new-wasted-count (+ (get total-wasted existing-produce) u1))
            (total-produce (get total-purchased existing-produce))
            (consumed-count (get total-consumed existing-produce))
            (new-rate (/ (* consumed-count u100) total-produce))
          )
          (map-set produce-stats
            { item-name: item-name }
            {
              total-purchased: total-produce,
              total-consumed: consumed-count,
              total-wasted: new-wasted-count,
              avg-days-to-consumption: (get avg-days-to-consumption existing-produce),
              consumption-rate: new-rate
            }
          )
        )
      true
    )
    
    (var-set total-wasted (+ (var-get total-wasted) u1))
    (update-global-waste-rate)
    
    (ok true)
  )
)

;; read only functions

(define-read-only (get-purchase (purchase-id uint))
  (map-get? produce-purchases { purchase-id: purchase-id })
)

(define-read-only (get-user-purchase (owner principal) (index uint))
  (match (map-get? user-purchases { owner: owner, index: index })
    user-purchase
      (map-get? produce-purchases { purchase-id: (get purchase-id user-purchase) })
    none
  )
)

(define-read-only (get-user-stats (owner principal))
  (map-get? user-stats { owner: owner })
)

(define-read-only (get-produce-stats (item-name (string-ascii 50)))
  (map-get? produce-stats { item-name: item-name })
)

(define-read-only (calculate-rot-probability (purchase-id uint))
  (match (map-get? produce-purchases { purchase-id: purchase-id })
    purchase
      (let
        (
          (current-block burn-block-height)
          (purchase-block (get purchase-block purchase))
          (estimated-rot (get estimated-rot-block purchase))
          (blocks-elapsed (- current-block purchase-block))
          (total-lifespan (- estimated-rot purchase-block))
        )
        (if (is-eq (get status purchase) "active")
          (if (>= current-block estimated-rot)
            (ok u100)
            (ok (/ (* blocks-elapsed u100) total-lifespan))
          )
          (ok u0)
        )
      )
    err-not-found
  )
)

(define-read-only (get-global-stats)
  (ok {
    total-purchases: (var-get total-purchases),
    total-consumed: (var-get total-consumed),
    total-wasted: (var-get total-wasted),
    global-waste-rate: (var-get global-waste-rate)
  })
)

(define-read-only (get-days-until-rot (purchase-id uint))
  (match (map-get? produce-purchases { purchase-id: purchase-id })
    purchase
      (let
        (
          (current-block burn-block-height)
          (estimated-rot (get estimated-rot-block purchase))
        )
        (if (>= current-block estimated-rot)
          (ok u0)
          (ok (- estimated-rot current-block))
        )
      )
    err-not-found
  )
)

;; private functions

(define-private (get-produce-lifespan (item-name (string-ascii 50)))
  (if (or (is-eq item-name "spinach") 
          (is-eq item-name "lettuce") 
          (is-eq item-name "arugula")
          (is-eq item-name "kale"))
    leafy-greens-lifespan
    (if (or (is-eq item-name "tomato") 
            (is-eq item-name "cucumber") 
            (is-eq item-name "zucchini")
            (is-eq item-name "pepper"))
      soft-vegetables-lifespan
      (if (or (is-eq item-name "carrot") 
              (is-eq item-name "potato") 
              (is-eq item-name "onion")
              (is-eq item-name "beet"))
        root-vegetables-lifespan
        default-lifespan
      )
    )
  )
)

(define-private (get-next-purchase-id)
  (let
    (
      (current (default-to u0 (get count (map-get? global-purchase-counter { counter-id: u0 }))))
      (next (+ current u1))
    )
    (map-set global-purchase-counter { counter-id: u0 } { count: next })
    current
  )
)

(define-private (get-user-purchase-count (owner principal))
  (default-to u0 (get count (map-get? user-purchase-counter { owner: owner })))
)

(define-private (increment-user-purchase-count (owner principal))
  (let
    (
      (current (get-user-purchase-count owner))
      (next (+ current u1))
    )
    (map-set user-purchase-counter { owner: owner } { count: next })
    next
  )
)

(define-private (calculate-optimism-score (consumption-rate uint))
  (if (>= consumption-rate u80)
    u100
    (if (>= consumption-rate u60)
      u75
      (if (>= consumption-rate u40)
        u50
        u25
      )
    )
  )
)

(define-private (update-global-waste-rate)
  (let
    (
      (total (var-get total-purchases))
      (wasted (var-get total-wasted))
    )
    (if (> total u0)
      (var-set global-waste-rate (/ (* wasted u100) total))
      (var-set global-waste-rate u0)
    )
  )
)
