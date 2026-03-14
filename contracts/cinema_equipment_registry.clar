;; title: cinema_equipment_registry
;; version: 1.0.0
;; summary: Smart contract for Cinema Equipment Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-equipment uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map equipment-registry
  { equipment-id: uint }
  {
    name: (string-ascii 100),
    equipment-type: (string-ascii 50),
    owner: principal,
    status: (string-ascii 20),
    purchase-date: uint,
    location: (string-ascii 100),
    created-at: uint
  }
)

(define-map equipment-history
  { equipment-id: uint, history-index: uint }
  {
    action: (string-ascii 50),
    timestamp: uint,
    performed-by: principal
  }
)

(define-map equipment-maintenance
  { equipment-id: uint }
  {
    last-maintenance: uint,
    next-maintenance: uint,
    maintenance-status: (string-ascii 20)
  }
)

(define-public (register-equipment (name (string-ascii 100)) (equipment-type (string-ascii 50)) (location (string-ascii 100)))
  (let
    (
      (equipment-id (+ (var-get total-equipment) u1))
    )
    (if (is-eq (len name) u0)
      (err ERR-INVALID-INPUT)
      (begin
        (map-set equipment-registry
          { equipment-id: equipment-id }
          {
            name: name,
            equipment-type: equipment-type,
            owner: tx-sender,
            status: "active",
            purchase-date: burn-block-height,
            location: location,
            created-at: burn-block-height
          }
        )
        (map-set equipment-maintenance
          { equipment-id: equipment-id }
          {
            last-maintenance: burn-block-height,
            next-maintenance: (+ burn-block-height u8640),
            maintenance-status: "good"
          }
        )
        (var-set total-equipment equipment-id)
        (ok equipment-id)
      )
    )
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status (string-ascii 20)))
  (let
    (
      (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
    )
    (match equipment
      equipment-data
      (if (is-eq (get owner equipment-data) tx-sender)
        (begin
          (map-set equipment-registry
            { equipment-id: equipment-id }
            (merge equipment-data { status: new-status })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (schedule-maintenance (equipment-id uint) (next-date uint))
  (let
    (
      (maintenance (map-get? equipment-maintenance { equipment-id: equipment-id }))
    )
    (match maintenance
      maint-data
      (begin
        (map-set equipment-maintenance
          { equipment-id: equipment-id }
          {
            last-maintenance: burn-block-height,
            next-maintenance: next-date,
            maintenance-status: "scheduled"
          }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (transfer-equipment (equipment-id uint) (new-owner principal))
  (let
    (
      (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
    )
    (match equipment
      equipment-data
      (if (is-eq (get owner equipment-data) tx-sender)
        (begin
          (map-set equipment-registry
            { equipment-id: equipment-id }
            (merge equipment-data { owner: new-owner })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-equipment-details (equipment-id uint))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

(define-read-only (get-maintenance-status (equipment-id uint))
  (map-get? equipment-maintenance { equipment-id: equipment-id })
)

(define-read-only (get-total-equipment)
  (ok (var-get total-equipment))
)
