;; title: double-booking-retcon-engine
;; version: 1.0.0
;; summary: Track events and attach post-hoc excuses for double bookings.
;; description:
;;   This contract lets a user register calendar events and later "retcon"
;;   (rewrite) the excuse for missing or double-booking that event. It is a
;;   playful example of modeling auditable-but-flexible history on-chain.

;; NOTE: This contract is fully self-contained. It makes no cross-contract
;; calls and uses no traits.

(define-constant ERR-EVENT-EXISTS (err u100))
(define-constant ERR-EVENT-NOT-FOUND (err u101))
(define-constant ERR-BAD-WINDOW (err u102))
(define-constant ERR-NOT-OWNER (err u103))

;; Data model

(define-data-var next-event-id uint u1)

(define-map events
  { owner: principal, event-id: uint }
  {
    start-height: uint,
    end-height: uint,
    title: (string-utf8 64),
    details: (optional (string-utf8 256)),
    excuse: (optional (string-utf8 256))
  }
)

(define-map retcon-count
  { owner: principal }
  {
    count: uint
  }
)

;; Utility helpers

(define-private (is-valid-window (start-height uint) (end-height uint))
  (>= end-height start-height)
)

(define-private (increment-retcon-count (who principal))
  (let ((current (default-to { count: u0 }
                   (map-get? retcon-count { owner: who }))))
    (map-set retcon-count
      { owner: who }
      { count: (+ u1 (get count current)) })
  )
)

;; Public functions

(define-public (create-event
    (start-height uint)
    (end-height uint)
    (title (string-utf8 64))
    (details (optional (string-utf8 256)))
  )
  (begin
    (if (not (is-valid-window start-height end-height))
        ERR-BAD-WINDOW
        (let ((id (var-get next-event-id))
              (owner tx-sender))
          (begin
            (map-set events
              { owner: owner, event-id: id }
              {
                start-height: start-height,
                end-height: end-height,
                title: title,
                details: details,
                excuse: none
              })
            (var-set next-event-id (+ id u1))
            (ok id)
          )
        )
    )
  )
)

(define-public (attach-excuse
    (event-id uint)
    (excuse (string-utf8 256))
  )
  (let ((key { owner: tx-sender, event-id: event-id })
        (existing (map-get? events { owner: tx-sender, event-id: event-id })))
    (match existing
      event-data
        (begin
          (map-set events
            key
            {
              start-height: (get start-height event-data),
              end-height: (get end-height event-data),
              title: (get title event-data),
              details: (get details event-data),
              excuse: (some excuse)
            })
          (increment-retcon-count tx-sender)
          (ok true)
        )
      (begin
        ERR-EVENT-NOT-FOUND
      )
    )
  )
)

(define-public (update-excuse
    (event-id uint)
    (excuse (string-utf8 256))
  )
  (let ((key { owner: tx-sender, event-id: event-id })
        (existing (map-get? events key)))
    (match existing
      event-data
        (begin
          (map-set events
            key
            {
              start-height: (get start-height event-data),
              end-height: (get end-height event-data),
              title: (get title event-data),
              details: (get details event-data),
              excuse: (some excuse)
            })
          (increment-retcon-count tx-sender)
          (ok true)
        )
      (begin
        ERR-EVENT-NOT-FOUND
      )
    )
  )
)

(define-public (delete-event (event-id uint))
  (let ((key { owner: tx-sender, event-id: event-id }))
    (match (map-get? events key)
      event-data
        (begin
          (map-delete events key)
          (ok true)
        )
      ERR-EVENT-NOT-FOUND
    )
  )
)

;; Read-only functions

(define-read-only (get-event (owner principal) (event-id uint))
  (map-get? events { owner: owner, event-id: event-id })
)

(define-read-only (get-retcon-count (owner principal))
  (default-to { count: u0 }
    (map-get? retcon-count { owner: owner }))
)

(define-read-only (has-excuse? (owner principal) (event-id uint))
  (match (map-get? events { owner: owner, event-id: event-id })
    event-data
      (is-some (get excuse event-data))
    false
  )
)

(define-read-only (list-event-window (owner principal) (event-id uint))
  (match (map-get? events { owner: owner, event-id: event-id })
    event-data
      {
        start-height: (get start-height event-data),
        end-height: (get end-height event-data)
      }
    { start-height: u0, end-height: u0 }
  )
)
