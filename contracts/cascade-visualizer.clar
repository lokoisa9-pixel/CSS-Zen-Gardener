;; cascade-visualizer.clar
;; Shows who wins the style battle and why
;;
;; This contract tracks CSS cascade rules, calculates specificity,
;; and provides visualization of style precedence and conflicts.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-invalid-specificity (err u204))
(define-constant err-unauthorized (err u205))

;; Specificity weight constants
(define-constant weight-id u100)
(define-constant weight-class u10)
(define-constant weight-element u1)

;; Data Variables
(define-data-var rule-count uint u0)
(define-data-var conflict-count uint u0)
(define-data-var total-analyses uint u0)

;; Data Maps
(define-map style-rules
  { rule-id: uint }
  {
    selector: (string-ascii 128),
    property: (string-ascii 64),
    value: (string-ascii 256),
    specificity: uint,
    importance: bool,
    source: (string-ascii 128),
    creator: principal,
    created-at: uint
  }
)

(define-map selector-specificity
  { selector: (string-ascii 128) }
  {
    id-count: uint,
    class-count: uint,
    element-count: uint,
    total-specificity: uint,
    inline: bool
  }
)

(define-map cascade-conflicts
  { target: (string-ascii 128), property: (string-ascii 64) }
  {
    winning-rule: uint,
    losing-rules: (list 10 uint),
    conflict-reason: (string-ascii 128),
    resolved-at: uint
  }
)

(define-map rule-hierarchy
  { rule-id: uint }
  {
    parent-rule: (optional uint),
    child-rules: (list 20 uint),
    depth-level: uint
  }
)

(define-map precedence-analysis
  { analysis-id: uint }
  {
    rule-a: uint,
    rule-b: uint,
    winner: uint,
    reason: (string-ascii 256),
    analyzed-by: principal,
    analyzed-at: uint
  }
)

;; Read-only functions
(define-read-only (get-style-rule (rule-id uint))
  (map-get? style-rules { rule-id: rule-id })
)

(define-read-only (get-rule-count)
  (var-get rule-count)
)

(define-read-only (get-conflict-count)
  (var-get conflict-count)
)

(define-read-only (get-total-analyses)
  (var-get total-analyses)
)

(define-read-only (get-selector-specificity (selector (string-ascii 128)))
  (map-get? selector-specificity { selector: selector })
)

(define-read-only (get-cascade-conflict (target (string-ascii 128)) (property (string-ascii 64)))
  (map-get? cascade-conflicts { target: target, property: property })
)

(define-read-only (get-rule-hierarchy (rule-id uint))
  (map-get? rule-hierarchy { rule-id: rule-id })
)

(define-read-only (get-precedence-analysis (analysis-id uint))
  (map-get? precedence-analysis { analysis-id: analysis-id })
)

(define-read-only (calculate-specificity (id-count uint) (class-count uint) (element-count uint))
  (ok (+ (* id-count weight-id) 
         (+ (* class-count weight-class) 
            (* element-count weight-element))))
)

(define-read-only (compare-specificity (spec-a uint) (spec-b uint))
  (if (> spec-a spec-b)
    (ok "a-wins")
    (if (< spec-a spec-b)
      (ok "b-wins")
      (ok "equal")
    )
  )
)

(define-read-only (get-winning-rule (rule-a-id uint) (rule-b-id uint))
  (let
    (
      (rule-a (unwrap! (map-get? style-rules { rule-id: rule-a-id }) err-not-found))
      (rule-b (unwrap! (map-get? style-rules { rule-id: rule-b-id }) err-not-found))
    )
    (if (get importance rule-a)
      (ok rule-a-id)
      (if (get importance rule-b)
        (ok rule-b-id)
        (if (> (get specificity rule-a) (get specificity rule-b))
          (ok rule-a-id)
          (if (< (get specificity rule-a) (get specificity rule-b))
            (ok rule-b-id)
            (ok rule-b-id) ;; Source order - later wins
          )
        )
      )
    )
  )
)

;; Public functions
(define-public (add-style-rule 
  (selector (string-ascii 128))
  (property (string-ascii 64))
  (value (string-ascii 256))
  (specificity uint)
  (importance bool)
  (source (string-ascii 128)))
  (let
    (
      (new-rule-id (+ (var-get rule-count) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> (len selector) u0) err-invalid-input)
    (asserts! (> (len property) u0) err-invalid-input)
    
    (map-set style-rules
      { rule-id: new-rule-id }
      {
        selector: selector,
        property: property,
        value: value,
        specificity: specificity,
        importance: importance,
        source: source,
        creator: tx-sender,
        created-at: current-block
      }
    )
    
    (var-set rule-count new-rule-id)
    (ok new-rule-id)
  )
)

(define-public (register-selector-specificity 
  (selector (string-ascii 128))
  (id-count uint)
  (class-count uint)
  (element-count uint)
  (inline bool))
  (let
    (
      (total-spec (unwrap! (calculate-specificity id-count class-count element-count) err-invalid-specificity))
    )
    (map-set selector-specificity
      { selector: selector }
      {
        id-count: id-count,
        class-count: class-count,
        element-count: element-count,
        total-specificity: total-spec,
        inline: inline
      }
    )
    (ok total-spec)
  )
)

(define-public (record-cascade-conflict
  (target (string-ascii 128))
  (property (string-ascii 64))
  (winning-rule uint)
  (losing-rules (list 10 uint))
  (reason (string-ascii 128)))
  (let
    (
      (current-block stacks-block-height)
    )
    (asserts! (is-some (map-get? style-rules { rule-id: winning-rule })) err-not-found)
    
    (map-set cascade-conflicts
      { target: target, property: property }
      {
        winning-rule: winning-rule,
        losing-rules: losing-rules,
        conflict-reason: reason,
        resolved-at: current-block
      }
    )
    
    (var-set conflict-count (+ (var-get conflict-count) u1))
    (ok true)
  )
)

(define-public (add-rule-hierarchy
  (rule-id uint)
  (parent-rule (optional uint))
  (depth-level uint))
  (let
    (
      (rule-data (unwrap! (map-get? style-rules { rule-id: rule-id }) err-not-found))
    )
    (map-set rule-hierarchy
      { rule-id: rule-id }
      {
        parent-rule: parent-rule,
        child-rules: (list),
        depth-level: depth-level
      }
    )
    (ok true)
  )
)

(define-public (analyze-precedence
  (rule-a-id uint)
  (rule-b-id uint)
  (reason (string-ascii 256)))
  (let
    (
      (winner (unwrap! (get-winning-rule rule-a-id rule-b-id) err-not-found))
      (analysis-id (+ (var-get total-analyses) u1))
      (current-block stacks-block-height)
    )
    (map-set precedence-analysis
      { analysis-id: analysis-id }
      {
        rule-a: rule-a-id,
        rule-b: rule-b-id,
        winner: winner,
        reason: reason,
        analyzed-by: tx-sender,
        analyzed-at: current-block
      }
    )
    
    (var-set total-analyses analysis-id)
    (ok winner)
  )
)

(define-public (update-rule-importance (rule-id uint) (importance bool))
  (let
    (
      (rule-data (unwrap! (map-get? style-rules { rule-id: rule-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator rule-data)) err-unauthorized)
    
    (map-set style-rules
      { rule-id: rule-id }
      (merge rule-data { importance: importance })
    )
    (ok true)
  )
)

(define-public (batch-add-rules 
  (rules-data (list 5 {
    selector: (string-ascii 128),
    property: (string-ascii 64),
    value: (string-ascii 256),
    specificity: uint,
    importance: bool,
    source: (string-ascii 128)
  })))
  (ok (map add-rule-internal rules-data))
)

;; Private functions
(define-private (add-rule-internal (rule-data {
  selector: (string-ascii 128),
  property: (string-ascii 64),
  value: (string-ascii 256),
  specificity: uint,
  importance: bool,
  source: (string-ascii 128)
}))
  (match (add-style-rule 
    (get selector rule-data)
    (get property rule-data)
    (get value rule-data)
    (get specificity rule-data)
    (get importance rule-data)
    (get source rule-data))
    success success
    error u0
  )
)

;; title: cascade-visualizer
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

