;; dead-class-composter.clar
;; Turns unused selectors into mulch
;;
;; This contract manages CSS selectors, tracking their usage status,
;; marking them as dead/unused, and maintaining historical records.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-already-dead (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var selector-count uint u0)
(define-data-var dead-selector-count uint u0)
(define-data-var total-cleanups uint u0)

;; Data Maps
(define-map selectors
  { selector-name: (string-ascii 128) }
  {
    owner: principal,
    usage-count: uint,
    created-at: uint,
    last-used: uint,
    is-dead: bool,
    marked-dead-at: (optional uint),
    specificity: uint
  }
)

(define-map selector-history
  { selector-name: (string-ascii 128), block: uint }
  {
    action: (string-ascii 32),
    actor: principal,
    timestamp: uint
  }
)

(define-map user-selectors
  { user: principal }
  { selector-list: (list 100 (string-ascii 128)) }
)

(define-map cleanup-recommendations
  { selector-name: (string-ascii 128) }
  {
    reason: (string-ascii 256),
    priority: uint,
    recommended-by: principal
  }
)

;; Read-only functions
(define-read-only (get-selector-info (selector-name (string-ascii 128)))
  (map-get? selectors { selector-name: selector-name })
)

(define-read-only (get-selector-count)
  (var-get selector-count)
)

(define-read-only (get-dead-selector-count)
  (var-get dead-selector-count)
)

(define-read-only (get-total-cleanups)
  (var-get total-cleanups)
)

(define-read-only (is-selector-dead (selector-name (string-ascii 128)))
  (match (map-get? selectors { selector-name: selector-name })
    selector-data (ok (get is-dead selector-data))
    err-not-found
  )
)

(define-read-only (get-selector-usage (selector-name (string-ascii 128)))
  (match (map-get? selectors { selector-name: selector-name })
    selector-data (ok (get usage-count selector-data))
    err-not-found
  )
)

(define-read-only (get-cleanup-recommendation (selector-name (string-ascii 128)))
  (map-get? cleanup-recommendations { selector-name: selector-name })
)

(define-read-only (get-user-selectors (user principal))
  (default-to 
    { selector-list: (list) }
    (map-get? user-selectors { user: user })
  )
)

(define-read-only (get-selector-history (selector-name (string-ascii 128)) (block uint))
  (map-get? selector-history { selector-name: selector-name, block: block })
)

(define-read-only (calculate-cleanup-priority (usage-count uint) (days-unused uint))
  (ok (+ (* days-unused u10) (if (< usage-count u5) u50 u0)))
)

;; Public functions
(define-public (register-selector (selector-name (string-ascii 128)) (specificity uint))
  (let
    (
      (current-block stacks-block-height)
      (sender tx-sender)
    )
    (asserts! (> (len selector-name) u0) err-invalid-input)
    (asserts! (is-none (map-get? selectors { selector-name: selector-name })) err-already-exists)
    
    (map-set selectors
      { selector-name: selector-name }
      {
        owner: sender,
        usage-count: u0,
        created-at: current-block,
        last-used: current-block,
        is-dead: false,
        marked-dead-at: none,
        specificity: specificity
      }
    )
    
    (map-set selector-history
      { selector-name: selector-name, block: current-block }
      {
        action: "registered",
        actor: sender,
        timestamp: current-block
      }
    )
    
    (var-set selector-count (+ (var-get selector-count) u1))
    (ok true)
  )
)

(define-public (increment-usage (selector-name (string-ascii 128)))
  (let
    (
      (selector-data (unwrap! (map-get? selectors { selector-name: selector-name }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (not (get is-dead selector-data)) err-already-dead)
    
    (map-set selectors
      { selector-name: selector-name }
      (merge selector-data {
        usage-count: (+ (get usage-count selector-data) u1),
        last-used: current-block
      })
    )
    
    (ok (+ (get usage-count selector-data) u1))
  )
)

(define-public (mark-as-dead (selector-name (string-ascii 128)))
  (let
    (
      (selector-data (unwrap! (map-get? selectors { selector-name: selector-name }) err-not-found))
      (current-block stacks-block-height)
      (sender tx-sender)
    )
    (asserts! (or (is-eq sender (get owner selector-data)) (is-eq sender contract-owner)) err-unauthorized)
    (asserts! (not (get is-dead selector-data)) err-already-dead)
    
    (map-set selectors
      { selector-name: selector-name }
      (merge selector-data {
        is-dead: true,
        marked-dead-at: (some current-block)
      })
    )
    
    (map-set selector-history
      { selector-name: selector-name, block: current-block }
      {
        action: "marked-dead",
        actor: sender,
        timestamp: current-block
      }
    )
    
    (var-set dead-selector-count (+ (var-get dead-selector-count) u1))
    (ok true)
  )
)

(define-public (revive-selector (selector-name (string-ascii 128)))
  (let
    (
      (selector-data (unwrap! (map-get? selectors { selector-name: selector-name }) err-not-found))
      (current-block stacks-block-height)
      (sender tx-sender)
    )
    (asserts! (or (is-eq sender (get owner selector-data)) (is-eq sender contract-owner)) err-unauthorized)
    (asserts! (get is-dead selector-data) err-invalid-input)
    
    (map-set selectors
      { selector-name: selector-name }
      (merge selector-data {
        is-dead: false,
        marked-dead-at: none,
        last-used: current-block
      })
    )
    
    (map-set selector-history
      { selector-name: selector-name, block: current-block }
      {
        action: "revived",
        actor: sender,
        timestamp: current-block
      }
    )
    
    (var-set dead-selector-count (- (var-get dead-selector-count) u1))
    (ok true)
  )
)

(define-public (add-cleanup-recommendation 
  (selector-name (string-ascii 128)) 
  (reason (string-ascii 256)) 
  (priority uint))
  (let
    (
      (selector-data (unwrap! (map-get? selectors { selector-name: selector-name }) err-not-found))
    )
    (map-set cleanup-recommendations
      { selector-name: selector-name }
      {
        reason: reason,
        priority: priority,
        recommended-by: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (perform-cleanup (selector-name (string-ascii 128)))
  (let
    (
      (selector-data (unwrap! (map-get? selectors { selector-name: selector-name }) err-not-found))
    )
    (asserts! (get is-dead selector-data) err-invalid-input)
    (var-set total-cleanups (+ (var-get total-cleanups) u1))
    (ok true)
  )
)

(define-public (batch-mark-dead (selectors-list (list 10 (string-ascii 128))))
  (ok (map mark-as-dead-internal selectors-list))
)

;; Private functions
(define-private (mark-as-dead-internal (selector-name (string-ascii 128)))
  (match (mark-as-dead selector-name)
    success true
    error false
  )
)

;; title: dead-class-composter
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

