(define-constant ERR_ALREADY_EXISTS u200)
(define-constant ERR_NOT_FOUND u201)
(define-constant ERR_UNAUTHORIZED u202)
(define-constant ERR_ALREADY_REVOKED u203)

(define-map proofs
  { hash: (buff 32) }
  { owner: principal, height: uint, revoked: bool }
)

(define-public (register (hash (buff 32)))
  (match (map-get? proofs { hash: hash })
    existing-proof (err ERR_ALREADY_EXISTS)
    (begin
      (map-set proofs { hash: hash } { owner: tx-sender, height: stacks-block-height, revoked: false })
      (ok true)
    )
  )
)

(define-read-only (get-record (hash (buff 32)))
  (map-get? proofs { hash: hash })
)

(define-read-only (exists (hash (buff 32)))
  (is-some (map-get? proofs { hash: hash }))
)

(define-read-only (is-revoked (hash (buff 32)))
  (match (map-get? proofs { hash: hash })
    proof-data (get revoked proof-data)
    false
  )
)

(define-read-only (is-owner (hash (buff 32)) (who principal))
  (match (map-get? proofs { hash: hash })
    proof-data (is-eq (get owner proof-data) who)
    false
  )
)

(define-public (transfer (hash (buff 32)) (new-owner principal))
  (match (map-get? proofs { hash: hash })
    proof-data
      (if (is-eq (get owner proof-data) tx-sender)
        (begin
          (map-set proofs { hash: hash } { owner: new-owner, height: (get height proof-data), revoked: (get revoked proof-data) })
          (ok true)
        )
        (err ERR_UNAUTHORIZED)
      )
    (err ERR_NOT_FOUND)
  )
)

(define-public (revoke (hash (buff 32)))
  (match (map-get? proofs { hash: hash })
    proof-data
      (if (is-eq (get owner proof-data) tx-sender)
        (if (get revoked proof-data)
          (err ERR_ALREADY_REVOKED)
          (begin
            (map-set proofs { hash: hash } { owner: (get owner proof-data), height: (get height proof-data), revoked: true })
            (ok true)
          )
        )
        (err ERR_UNAUTHORIZED)
      )
    (err ERR_NOT_FOUND)
  )
)
