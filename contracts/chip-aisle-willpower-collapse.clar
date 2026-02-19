;; title: chip-aisle-willpower-collapse
;; version: 1.0.0
;; summary: Tracks seconds between entering snack aisle and cart contamination
;; description: Monitors willpower collapse events and shopping behavior patterns

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-invalid-entry (err u101))
(define-constant err-no-active-entry (err u102))
(define-constant err-already-contaminated (err u103))
(define-constant err-invalid-time (err u104))
(define-constant err-not-found (err u105))

;; Scoring thresholds (seconds)
(define-constant excellent-resistance u300)  ;; 5+ minutes
(define-constant good-resistance u180)       ;; 3-5 minutes
(define-constant fair-resistance u60)        ;; 1-3 minutes
;; Below 60 seconds is poor resistance

;; data vars
(define-data-var total-events uint u0)
(define-data-var total-collapses uint u0)
(define-data-var global-avg-resistance uint u0)

;; data maps
;; Store active aisle entry for each user
(define-map active-entries
  { user: principal }
  { 
    entry-block: uint,
    entry-time: uint,
    aisle-name: (string-ascii 50)
  }
)

;; Store completed contamination events
(define-map contamination-events
  { user: principal, event-id: uint }
  {
    entry-time: uint,
    contamination-time: uint,
    seconds-to-collapse: uint,
    resistance-score: uint,
    aisle-name: (string-ascii 50)
  }
)

;; Track user statistics
(define-map user-stats
  { user: principal }
  {
    total-entries: uint,
    total-contaminations: uint,
    best-resistance: uint,
    worst-resistance: uint,
    avg-resistance: uint,
    total-resistance-sum: uint
  }
)

;; Track per-user event counter
(define-map user-event-counter
  { user: principal }
  { count: uint }
)

;; Track aisle-specific statistics
(define-map aisle-stats
  { aisle-name: (string-ascii 50) }
  {
    total-entries: uint,
    total-contaminations: uint,
    avg-collapse-time: uint
  }
)

;; public functions

;; Record entry into snack aisle
(define-public (record-aisle-entry (aisle (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (current-time burn-block-height)
    )
    ;; Check if user already has an active entry
    (asserts! (is-none (map-get? active-entries { user: caller })) err-already-contaminated)
    
    ;; Store the entry
    (map-set active-entries
      { user: caller }
      {
        entry-block: current-time,
        entry-time: current-time,
        aisle-name: aisle
      }
    )
    
    ;; Update user stats
    (match (map-get? user-stats { user: caller })
      existing-stats
        (map-set user-stats
          { user: caller }
          (merge existing-stats { total-entries: (+ (get total-entries existing-stats) u1) })
        )
      ;; Initialize stats if first time
      (map-set user-stats
        { user: caller }
        {
          total-entries: u1,
          total-contaminations: u0,
          best-resistance: u0,
          worst-resistance: u0,
          avg-resistance: u0,
          total-resistance-sum: u0
        }
      )
    )
    
    ;; Update aisle stats
    (match (map-get? aisle-stats { aisle-name: aisle })
      existing-aisle
        (map-set aisle-stats
          { aisle-name: aisle }
          (merge existing-aisle { total-entries: (+ (get total-entries existing-aisle) u1) })
        )
      ;; Initialize aisle stats
      (map-set aisle-stats
        { aisle-name: aisle }
        {
          total-entries: u1,
          total-contaminations: u0,
          avg-collapse-time: u0
        }
      )
    )
    
    ;; Increment global counter
    (var-set total-events (+ (var-get total-events) u1))
    
    (ok true)
  )
)

;; Record cart contamination (impulse purchase)
(define-public (record-cart-contamination (seconds-elapsed uint))
  (let
    (
      (caller tx-sender)
      (entry-data (unwrap! (map-get? active-entries { user: caller }) err-no-active-entry))
      (entry-time (get entry-time entry-data))
      (current-time burn-block-height)
      (aisle (get aisle-name entry-data))
      (resistance-score (calculate-resistance-score seconds-elapsed))
      (event-id (get-next-event-id caller))
    )
    ;; Validate time
    (asserts! (> seconds-elapsed u0) err-invalid-time)
    
    ;; Store contamination event
    (map-set contamination-events
      { user: caller, event-id: event-id }
      {
        entry-time: entry-time,
        contamination-time: current-time,
        seconds-to-collapse: seconds-elapsed,
        resistance-score: resistance-score,
        aisle-name: aisle
      }
    )
    
    ;; Update user stats
    (let
      (
        (stats (unwrap! (map-get? user-stats { user: caller }) err-not-found))
        (new-total (+ (get total-contaminations stats) u1))
        (new-sum (+ (get total-resistance-sum stats) seconds-elapsed))
        (new-avg (/ new-sum new-total))
        (new-best (if (or (is-eq (get best-resistance stats) u0) (> seconds-elapsed (get best-resistance stats)))
                     seconds-elapsed
                     (get best-resistance stats)))
        (new-worst (if (or (is-eq (get worst-resistance stats) u0) (< seconds-elapsed (get worst-resistance stats)))
                      seconds-elapsed
                      (get worst-resistance stats)))
      )
      (map-set user-stats
        { user: caller }
        {
          total-entries: (get total-entries stats),
          total-contaminations: new-total,
          best-resistance: new-best,
          worst-resistance: new-worst,
          avg-resistance: new-avg,
          total-resistance-sum: new-sum
        }
      )
    )
    
    ;; Update aisle stats
    (match (map-get? aisle-stats { aisle-name: aisle })
      existing-aisle
        (let
          (
            (new-contam-total (+ (get total-contaminations existing-aisle) u1))
            (current-avg (get avg-collapse-time existing-aisle))
            (new-avg (if (is-eq current-avg u0)
                        seconds-elapsed
                        (/ (+ (* current-avg (get total-contaminations existing-aisle)) seconds-elapsed) new-contam-total)))
          )
          (map-set aisle-stats
            { aisle-name: aisle }
            {
              total-entries: (get total-entries existing-aisle),
              total-contaminations: new-contam-total,
              avg-collapse-time: new-avg
            }
          )
        )
      ;; Should not happen but handle gracefully
      true
    )
    
    ;; Remove active entry
    (map-delete active-entries { user: caller })
    
    ;; Update global stats
    (var-set total-collapses (+ (var-get total-collapses) u1))
    
    (ok { event-id: event-id, resistance-score: resistance-score })
  )
)

;; Cancel active entry (user left aisle without purchasing)
(define-public (cancel-aisle-entry)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-some (map-get? active-entries { user: caller })) err-no-active-entry)
    (map-delete active-entries { user: caller })
    (ok true)
  )
)

;; read only functions

;; Get user's active entry
(define-read-only (get-active-entry (user principal))
  (map-get? active-entries { user: user })
)

;; Get specific contamination event
(define-read-only (get-contamination-event (user principal) (event-id uint))
  (map-get? contamination-events { user: user, event-id: event-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get aisle statistics
(define-read-only (get-aisle-stats (aisle (string-ascii 50)))
  (map-get? aisle-stats { aisle-name: aisle })
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-events: (var-get total-events),
    total-collapses: (var-get total-collapses),
    global-avg-resistance: (var-get global-avg-resistance)
  })
)

;; Get resistance level description
(define-read-only (get-resistance-level (seconds uint))
  (if (>= seconds excellent-resistance)
    (ok "excellent")
    (if (>= seconds good-resistance)
      (ok "good")
      (if (>= seconds fair-resistance)
        (ok "fair")
        (ok "poor")
      )
    )
  )
)

;; private functions

;; Calculate resistance score (0-100)
(define-private (calculate-resistance-score (seconds uint))
  (if (>= seconds excellent-resistance)
    u100
    (if (>= seconds good-resistance)
      u75
      (if (>= seconds fair-resistance)
        u50
        u25
      )
    )
  )
)

;; Get next event ID for user
(define-private (get-next-event-id (user principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-event-counter { user: user }))))
      (next-count (+ current-count u1))
    )
    (map-set user-event-counter { user: user } { count: next-count })
    current-count
  )
)

