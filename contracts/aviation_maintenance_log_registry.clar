;; title: aviation_maintenance_log_registry
;; version: 1.0.0
;; summary: Smart contract for Aviation Maintenance Log Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

;; Data structures
(define-map maintenance-logs
  { log-id: uint }
  {
    aircraft-tail: (string-ascii 20),
    maintenance-type: (string-ascii 50),
    technician: principal,
    hours-worked: uint,
    parts-replaced: (string-ascii 200),
    completion-date: uint,
    created-at: uint
  }
)

(define-map aircraft-registry
  { tail-number: (string-ascii 20) }
  {
    owner: principal,
    total-maintenance-hours: uint,
    last-maintenance-block: uint,
    is-active: bool
  }
)

(define-map log-counter
  { owner: principal }
  { count: uint }
)

;; State variables
(define-data-var next-log-id uint u1)
(define-data-var contract-owner principal tx-sender)

;; Register an aircraft
(define-public (register-aircraft (tail-number (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? aircraft-registry { tail-number: tail-number })) (err ERR-ALREADY-EXISTS))
    (map-set aircraft-registry
      { tail-number: tail-number }
      {
        owner: tx-sender,
        total-maintenance-hours: u0,
        last-maintenance-block: burn-block-height,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Log maintenance work
(define-public (log-maintenance
  (tail-number (string-ascii 20))
  (maintenance-type (string-ascii 50))
  (hours-worked uint)
  (parts-replaced (string-ascii 200))
)
  (let ((log-id (var-get next-log-id)))
    (match (map-get? aircraft-registry { tail-number: tail-number })
      aircraft (begin
        (asserts! (is-eq (get is-active aircraft) true) (err ERR-INVALID-INPUT))
        (map-set maintenance-logs
          { log-id: log-id }
          {
            aircraft-tail: tail-number,
            maintenance-type: maintenance-type,
            technician: tx-sender,
            hours-worked: hours-worked,
            parts-replaced: parts-replaced,
            completion-date: burn-block-height,
            created-at: burn-block-height
          }
        )
        (map-set aircraft-registry
          { tail-number: tail-number }
          (merge aircraft {
            total-maintenance-hours: (+ (get total-maintenance-hours aircraft) hours-worked),
            last-maintenance-block: burn-block-height
          })
        )
        (var-set next-log-id (+ log-id u1))
        (ok log-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Retrieve maintenance log
(define-read-only (get-maintenance-log (log-id uint))
  (map-get? maintenance-logs { log-id: log-id })
)

;; Get aircraft information
(define-read-only (get-aircraft-info (tail-number (string-ascii 20)))
  (map-get? aircraft-registry { tail-number: tail-number })
)

;; Get total maintenance hours for aircraft
(define-read-only (get-total-hours (tail-number (string-ascii 20)))
  (match (map-get? aircraft-registry { tail-number: tail-number })
    aircraft (ok (get total-maintenance-hours aircraft))
    (err ERR-NOT-FOUND)
  )
)

;; Deactivate aircraft
(define-public (deactivate-aircraft (tail-number (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (match (map-get? aircraft-registry { tail-number: tail-number })
      aircraft (begin
        (map-set aircraft-registry
          { tail-number: tail-number }
          (merge aircraft { is-active: false })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
