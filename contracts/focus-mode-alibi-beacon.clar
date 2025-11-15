;; title: focus-mode-alibi-beacon
;; version: 1.0.0
;; summary: Broadcast time-bounded focus-mode alibis.
;; description:
;;   This contract allows users to record periods where they claim to be
;;   in "focus mode" (deep work, strategy review, etc.). Others can query
;;   whether a user claimed to be focused at a given block height.

;; NOTE: This contract is also self-contained. It makes no cross-contract
;; calls and introduces no traits.

(define-constant ERR-SESSION-EXISTS (err u200))
(define-constant ERR-SESSION-NOT-FOUND (err u201))
(define-constant ERR-BAD-WINDOW (err u202))
(define-constant ERR-NOT-OWNER (err u203))

(define-data-var next-session-id uint u1)

(define-map sessions
  { owner: principal, session-id: uint }
  {
    start-height: uint,
    end-height: uint,
    reason: (string-utf8 64),
    public: bool
  }
)

(define-private (valid-window? (start-height uint) (end-height uint))
  (>= end-height start-height)
)

;; Public functions

(define-public (start-focus-session
    (start-height uint)
    (end-height uint)
    (reason (string-utf8 64))
    (public bool)
  )
  (begin
    (if (not (valid-window? start-height end-height))
        ERR-BAD-WINDOW
        (let ((id (var-get next-session-id))
              (owner tx-sender))
          (begin
            (map-set sessions
              { owner: owner, session-id: id }
              {
                start-height: start-height,
                end-height: end-height,
                reason: reason,
                public: public
              })
            (var-set next-session-id (+ id u1))
            (ok id)
          )
        )
    )
  )
)

(define-public (update-session
    (session-id uint)
    (start-height uint)
    (end-height uint)
    (reason (string-utf8 64))
    (public bool)
  )
  (let ((key { owner: tx-sender, session-id: session-id })
        (existing (map-get? sessions key)))
    (if (not (valid-window? start-height end-height))
        ERR-BAD-WINDOW
        (match existing
          session
            (begin
              (map-set sessions
                key
                {
                  start-height: start-height,
                  end-height: end-height,
                  reason: reason,
                  public: public
                })
              (ok true)
            )
          ERR-SESSION-NOT-FOUND
        )
    )
  )
)

(define-public (delete-session (session-id uint))
  (let ((key { owner: tx-sender, session-id: session-id }))
    (match (map-get? sessions key)
      session
        (begin
          (map-delete sessions key)
          (ok true)
        )
      ERR-SESSION-NOT-FOUND
    )
  )
)

;; Read-only helpers

(define-read-only (get-session (owner principal) (session-id uint))
  (map-get? sessions { owner: owner, session-id: session-id })
)

(define-read-only (was-in-focus-mode
    (owner principal)
    (height uint)
  )
  ;; For simplicity and determinism, this function only checks a
  ;; single session id: u1. Clients can store their primary focus
  ;; session at id u1 if they want this helper to succeed.
  (match (map-get? sessions { owner: owner, session-id: u1 })
    s
      (and (get public s)
           (>= height (get start-height s))
           (<= height (get end-height s)))
    false
  )
)

(define-read-only (focus-window-for
    (owner principal)
    (session-id uint)
  )
  (match (map-get? sessions { owner: owner, session-id: session-id })
    s
      {
        start-height: (get start-height s),
        end-height: (get end-height s)
      }
    { start-height: u0, end-height: u0 }
  )
)
