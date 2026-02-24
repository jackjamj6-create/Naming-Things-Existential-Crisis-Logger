;; temp-final-final2-copy-nomenclature-entropy
;; Analyzes filename degradation when semantic meaning runs out

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-chain (err u203))
(define-constant err-entropy-overflow (err u204))
(define-constant err-invalid-filename (err u205))
(define-constant max-evolution-length u50)
(define-constant max-filename-length u100)
(define-constant critical-entropy-threshold u75)
(define-constant degradation-keywords-count u10)

;; Data Variables
(define-data-var chain-counter uint u0)
(define-data-var total-entropy-score uint u0)
(define-data-var critical-entropy-chains uint u0)

;; Data Maps
(define-map filename-chains
  { chain-id: uint }
  {
    owner: principal,
    original-filename: (string-ascii 100),
    current-filename: (string-ascii 100),
    original-description: (string-ascii 200),
    evolution-count: uint,
    entropy-score: uint,
    is-critical: bool,
    project-context: (string-ascii 50),
    created-at: uint,
    last-updated: uint
  }
)

(define-map evolution-history
  { chain-id: uint, evolution-index: uint }
  {
    filename: (string-ascii 100),
    timestamp: uint,
    entropy-delta: uint,
    degradation-indicators: uint
  }
)

(define-map project-entropy-stats
  { project: (string-ascii 50) }
  {
    total-chains: uint,
    average-entropy: uint,
    critical-count: uint,
    highest-entropy: uint,
    total-evolutions: uint
  }
)

(define-map degradation-patterns
  { pattern: (string-ascii 20) }
  { occurrence-count: uint, severity-weight: uint }
)

;; Initialize common degradation patterns
(map-set degradation-patterns { pattern: "temp" } { occurrence-count: u0, severity-weight: u5 })
(map-set degradation-patterns { pattern: "final" } { occurrence-count: u0, severity-weight: u7 })
(map-set degradation-patterns { pattern: "copy" } { occurrence-count: u0, severity-weight: u6 })
(map-set degradation-patterns { pattern: "backup" } { occurrence-count: u0, severity-weight: u4 })
(map-set degradation-patterns { pattern: "old" } { occurrence-count: u0, severity-weight: u5 })
(map-set degradation-patterns { pattern: "new" } { occurrence-count: u0, severity-weight: u3 })
(map-set degradation-patterns { pattern: "test" } { occurrence-count: u0, severity-weight: u2 })
(map-set degradation-patterns { pattern: "draft" } { occurrence-count: u0, severity-weight: u3 })
(map-set degradation-patterns { pattern: "wtf" } { occurrence-count: u0, severity-weight: u10 })
(map-set degradation-patterns { pattern: "asdf" } { occurrence-count: u0, severity-weight: u8 })

;; Read-only functions
(define-read-only (get-filename-chain (id uint))
  (map-get? filename-chains { chain-id: id })
)

(define-read-only (get-evolution-entry (id uint) (evolution-index uint))
  (map-get? evolution-history { chain-id: id, evolution-index: evolution-index })
)

(define-read-only (get-project-stats (project (string-ascii 50)))
  (map-get? project-entropy-stats { project: project })
)

(define-read-only (get-degradation-pattern (pattern (string-ascii 20)))
  (map-get? degradation-patterns { pattern: pattern })
)

(define-read-only (get-total-critical-chains)
  (ok (var-get critical-entropy-chains))
)

(define-read-only (is-filename-critical (id uint))
  (let (
    (chain (unwrap! (get-filename-chain id) err-not-found))
  )
    (ok (get is-critical chain))
  )
)

(define-read-only (calculate-entropy-from-indicators (indicator-count uint))
  (let (
    (base-entropy (* indicator-count u8))
    (normalized-entropy (if (> base-entropy u100) u100 base-entropy))
  )
    (ok normalized-entropy)
  )
)

;; Private functions
(define-private (contains-char (text (string-ascii 100)) (char (string-ascii 1)))
  (is-some (index-of? text char))
)

(define-private (count-degradation-indicators (filename (string-ascii 100)))
  (let (
    ;; Check for common single character indicators
    (has-underscore (if (contains-char filename "_") u1 u0))
    (has-dash (if (contains-char filename "-") u1 u0))
    (has-number (if (contains-char filename "2") u1 u0))
    (has-number-alt (if (contains-char filename "3") u1 u0))
    (has-v (if (contains-char filename "v") u1 u0))
    (has-x (if (contains-char filename "x") u1 u0))
  )
    ;; Simple heuristic: multiple special chars or numbers suggest degradation
    (+ has-underscore (+ has-dash (+ has-number (+ has-number-alt (+ has-v has-x)))))
  )
)

(define-private (update-pattern-counts (filename (string-ascii 100)))
  (begin
    ;; Check for common degradation indicators using single char lookups
    (if (contains-char filename "_")
      (let ((pattern-data (default-to { occurrence-count: u0, severity-weight: u5 } (get-degradation-pattern "temp"))))
        (map-set degradation-patterns { pattern: "temp" } 
          (merge pattern-data { occurrence-count: (+ (get occurrence-count pattern-data) u1) })))
      true)
    
    (if (contains-char filename "2")
      (let ((pattern-data (default-to { occurrence-count: u0, severity-weight: u7 } (get-degradation-pattern "final"))))
        (map-set degradation-patterns { pattern: "final" } 
          (merge pattern-data { occurrence-count: (+ (get occurrence-count pattern-data) u1) })))
      true)
    
    (if (contains-char filename "-")
      (let ((pattern-data (default-to { occurrence-count: u0, severity-weight: u6 } (get-degradation-pattern "copy"))))
        (map-set degradation-patterns { pattern: "copy" } 
          (merge pattern-data { occurrence-count: (+ (get occurrence-count pattern-data) u1) })))
      true)
    
    true
  )
)

;; Public functions
(define-public (initialize-filename-chain 
  (original-filename (string-ascii 100)) 
  (description (string-ascii 200))
  (project (string-ascii 50))
  (timestamp uint))
  (let (
    (new-chain-id (+ (var-get chain-counter) u1))
    (owner tx-sender)
    (indicators (count-degradation-indicators original-filename))
    (initial-entropy (if (> indicators u0) (* indicators u5) u0))
  )
    (asserts! (is-none (get-filename-chain new-chain-id)) err-already-exists)
    
    (map-set filename-chains
      { chain-id: new-chain-id }
      {
        owner: owner,
        original-filename: original-filename,
        current-filename: original-filename,
        original-description: description,
        evolution-count: u0,
        entropy-score: initial-entropy,
        is-critical: false,
        project-context: project,
        created-at: timestamp,
        last-updated: timestamp
      }
    )
    
    ;; Record initial evolution entry
    (map-set evolution-history
      { chain-id: new-chain-id, evolution-index: u0 }
      {
        filename: original-filename,
        timestamp: timestamp,
        entropy-delta: u0,
        degradation-indicators: indicators
      }
    )
    
    ;; Update project stats
    (let (
      (proj-stats (default-to
        {
          total-chains: u0,
          average-entropy: u0,
          critical-count: u0,
          highest-entropy: u0,
          total-evolutions: u0
        }
        (get-project-stats project)
      ))
    )
      (map-set project-entropy-stats
        { project: project }
        {
          total-chains: (+ (get total-chains proj-stats) u1),
          average-entropy: (get average-entropy proj-stats),
          critical-count: (get critical-count proj-stats),
          highest-entropy: (if (> initial-entropy (get highest-entropy proj-stats)) 
                              initial-entropy 
                              (get highest-entropy proj-stats)),
          total-evolutions: (get total-evolutions proj-stats)
        }
      )
    )
    
    (var-set chain-counter new-chain-id)
    (ok new-chain-id)
  )
)

(define-public (record-filename-evolution 
  (id uint) 
  (new-filename (string-ascii 100))
  (timestamp uint))
  (let (
    (chain (unwrap! (get-filename-chain id) err-not-found))
    (evolution-index (+ (get evolution-count chain) u1))
    (indicators (count-degradation-indicators new-filename))
    (previous-entropy (get entropy-score chain))
    (entropy-increase (* indicators u8))
    (new-entropy (+ previous-entropy entropy-increase))
    (capped-entropy (if (> new-entropy u100) u100 new-entropy))
    (is-now-critical (>= capped-entropy critical-entropy-threshold))
  )
    (asserts! (is-eq (get owner chain) tx-sender) err-unauthorized)
    (asserts! (< evolution-index max-evolution-length) err-invalid-chain)
    
    ;; Update degradation pattern counts
    (update-pattern-counts new-filename)
    
    ;; Record evolution
    (map-set evolution-history
      { chain-id: id, evolution-index: evolution-index }
      {
        filename: new-filename,
        timestamp: timestamp,
        entropy-delta: entropy-increase,
        degradation-indicators: indicators
      }
    )
    
    ;; Update chain
    (map-set filename-chains
      { chain-id: id }
      (merge chain {
        current-filename: new-filename,
        evolution-count: evolution-index,
        entropy-score: capped-entropy,
        is-critical: is-now-critical,
        last-updated: timestamp
      })
    )
    
    ;; Update critical counter if threshold crossed
    (if (and is-now-critical (not (get is-critical chain)))
      (var-set critical-entropy-chains (+ (var-get critical-entropy-chains) u1))
      true
    )
    
    ;; Update project stats
    (let (
      (project (get project-context chain))
      (proj-stats (unwrap! (get-project-stats project) err-not-found))
    )
      (map-set project-entropy-stats
        { project: project }
        (merge proj-stats {
          total-evolutions: (+ (get total-evolutions proj-stats) u1),
          highest-entropy: (if (> capped-entropy (get highest-entropy proj-stats)) 
                              capped-entropy 
                              (get highest-entropy proj-stats))
        })
      )
    )
    
    (ok capped-entropy)
  )
)

(define-public (flag-manual-critical (id uint))
  (let (
    (chain (unwrap! (get-filename-chain id) err-not-found))
  )
    (asserts! (is-eq (get owner chain) tx-sender) err-unauthorized)
    
    (map-set filename-chains
      { chain-id: id }
      (merge chain { is-critical: true })
    )
    
    (if (not (get is-critical chain))
      (var-set critical-entropy-chains (+ (var-get critical-entropy-chains) u1))
      true
    )
    
    (ok true)
  )
)

;; title: temp-final-final2-copy-nomenclature-entropy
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

