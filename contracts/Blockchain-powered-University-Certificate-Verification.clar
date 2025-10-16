(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-university (err u104))
(define-constant err-certificate-revoked (err u105))
(define-constant err-invalid-student (err u106))
(define-constant err-already-endorsed (err u107))
(define-constant err-endorsement-not-found (err u108))
(define-constant err-invalid-endorsement (err u109))

(define-map universities
    { university-id: uint }
    {
        name: (string-ascii 100),
        admin: principal,
        is-active: bool,
        registered-at: uint,
    }
)

(define-map university-authorizers
    {
        university-id: uint,
        authorizer: principal,
    }
    { authorized-at: uint }
)

(define-map certificates
    { certificate-id: uint }
    {
        university-id: uint,
        student-address: principal,
        student-name: (string-ascii 100),
        degree: (string-ascii 100),
        graduation-date: uint,
        issued-at: uint,
        issuer: principal,
        is-revoked: bool,
    }
)

(define-map certificate-hashes
    { hash: (buff 32) }
    { certificate-id: uint }
)

(define-map student-certificates
    {
        student: principal,
        university-id: uint,
    }
    { certificate-ids: (list 20 uint) }
)

(define-map certificate-endorsements
    {
        certificate-id: uint,
        endorser: principal,
    }
    {
        organization-name: (string-ascii 100),
        endorser-role: (string-ascii 50),
        endorsement-comment: (string-ascii 300),
        endorsement-date: uint,
        verified: bool,
    }
)

(define-map endorsement-counts
    { certificate-id: uint }
    { count: uint }
)

(define-data-var next-university-id uint u1)
(define-data-var next-certificate-id uint u1)

(define-public (register-university
        (name (string-ascii 100))
        (admin principal)
    )
    (let ((university-id (var-get next-university-id)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts!
            (map-insert universities { university-id: university-id } {
                name: name,
                admin: admin,
                is-active: true,
                registered-at: stacks-block-height,
            })
            err-already-exists
        )
        (var-set next-university-id (+ university-id u1))
        (ok university-id)
    )
)

(define-public (add-university-authorizer
        (university-id uint)
        (authorizer principal)
    )
    (let ((university-data (unwrap! (map-get? universities { university-id: university-id })
            err-not-found
        )))
        (asserts!
            (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get admin university-data)))
            err-unauthorized
        )
        (asserts! (get is-active university-data) err-invalid-university)
        (map-set university-authorizers {
            university-id: university-id,
            authorizer: authorizer,
        } { authorized-at: stacks-block-height }
        )
        (ok true)
    )
)

(define-public (remove-university-authorizer
        (university-id uint)
        (authorizer principal)
    )
    (let ((university-data (unwrap! (map-get? universities { university-id: university-id })
            err-not-found
        )))
        (asserts!
            (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get admin university-data)))
            err-unauthorized
        )
        (map-delete university-authorizers {
            university-id: university-id,
            authorizer: authorizer,
        })
        (ok true)
    )
)

(define-public (issue-certificate
        (university-id uint)
        (student-address principal)
        (student-name (string-ascii 100))
        (degree (string-ascii 100))
        (graduation-date uint)
        (certificate-hash (buff 32))
    )
    (let (
            (certificate-id (var-get next-certificate-id))
            (university-data (unwrap! (map-get? universities { university-id: university-id })
                err-invalid-university
            ))
        )
        (asserts! (get is-active university-data) err-invalid-university)
        (asserts!
            (or
                (is-eq tx-sender (get admin university-data))
                (is-some (map-get? university-authorizers {
                    university-id: university-id,
                    authorizer: tx-sender,
                }))
            )
            err-unauthorized
        )
        (asserts!
            (is-none (map-get? certificate-hashes { hash: certificate-hash }))
            err-already-exists
        )

        (asserts!
            (map-insert certificates { certificate-id: certificate-id } {
                university-id: university-id,
                student-address: student-address,
                student-name: student-name,
                degree: degree,
                graduation-date: graduation-date,
                issued-at: stacks-block-height,
                issuer: tx-sender,
                is-revoked: false,
            })
            err-already-exists
        )

        (map-set certificate-hashes { hash: certificate-hash } { certificate-id: certificate-id })

        (let ((current-certs (default-to (list)
                (get certificate-ids
                    (map-get? student-certificates {
                        student: student-address,
                        university-id: university-id,
                    })
                ))))
            (map-set student-certificates {
                student: student-address,
                university-id: university-id,
            } { certificate-ids: (unwrap! (as-max-len? (append current-certs certificate-id) u20)
                err-invalid-student
            ) }
            )
        )

        (var-set next-certificate-id (+ certificate-id u1))
        (ok certificate-id)
    )
)

(define-public (revoke-certificate (certificate-id uint))
    (let (
            (certificate-data (unwrap! (map-get? certificates { certificate-id: certificate-id })
                err-not-found
            ))
            (university-data (unwrap!
                (map-get? universities { university-id: (get university-id certificate-data) })
                err-invalid-university
            ))
        )
        (asserts!
            (or
                (is-eq tx-sender (get admin university-data))
                (is-eq tx-sender (get issuer certificate-data))
                (is-some (map-get? university-authorizers {
                    university-id: (get university-id certificate-data),
                    authorizer: tx-sender,
                }))
            )
            err-unauthorized
        )
        (map-set certificates { certificate-id: certificate-id }
            (merge certificate-data { is-revoked: true })
        )
        (ok true)
    )
)

(define-public (update-university-status
        (university-id uint)
        (is-active bool)
    )
    (let ((university-data (unwrap! (map-get? universities { university-id: university-id })
            err-not-found
        )))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set universities { university-id: university-id }
            (merge university-data { is-active: is-active })
        )
        (ok true)
    )
)

(define-public (transfer-university-admin
        (university-id uint)
        (new-admin principal)
    )
    (let ((university-data (unwrap! (map-get? universities { university-id: university-id })
            err-not-found
        )))
        (asserts!
            (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get admin university-data)))
            err-unauthorized
        )
        (map-set universities { university-id: university-id }
            (merge university-data { admin: new-admin })
        )
        (ok true)
    )
)

(define-read-only (get-university (university-id uint))
    (map-get? universities { university-id: university-id })
)

(define-read-only (get-certificate (certificate-id uint))
    (map-get? certificates { certificate-id: certificate-id })
)

(define-read-only (get-certificate-by-hash (certificate-hash (buff 32)))
    (match (map-get? certificate-hashes { hash: certificate-hash })
        hash-data (map-get? certificates { certificate-id: (get certificate-id hash-data) })
        none
    )
)

(define-read-only (verify-certificate (certificate-id uint))
    (match (map-get? certificates { certificate-id: certificate-id })
        certificate-data (let ((university-data (unwrap!
                (map-get? universities { university-id: (get university-id certificate-data) })
                (some false)
            )))
            (some (and
                (not (get is-revoked certificate-data))
                (get is-active university-data)
            ))
        )
        (some false)
    )
)

(define-read-only (verify-certificate-by-hash (certificate-hash (buff 32)))
    (match (map-get? certificate-hashes { hash: certificate-hash })
        hash-data (verify-certificate (get certificate-id hash-data))
        (some false)
    )
)

(define-read-only (is-university-authorizer
        (university-id uint)
        (authorizer principal)
    )
    (is-some (map-get? university-authorizers {
        university-id: university-id,
        authorizer: authorizer,
    }))
)

(define-read-only (get-student-certificates
        (student principal)
        (university-id uint)
    )
    (map-get? student-certificates {
        student: student,
        university-id: university-id,
    })
)

(define-read-only (get-contract-info)
    {
        total-universities: (- (var-get next-university-id) u1),
        total-certificates: (- (var-get next-certificate-id) u1),
        contract-owner: contract-owner,
    }
)

(define-read-only (batch-verify-certificates (certificate-ids (list 10 uint)))
    (map verify-certificate certificate-ids)
)

;; Certificate Endorsement Feature

(define-public (endorse-certificate
        (certificate-id uint)
        (organization-name (string-ascii 100))
        (endorser-role (string-ascii 50))
        (endorsement-comment (string-ascii 300))
    )
    (let (
            (certificate-data (unwrap! (map-get? certificates { certificate-id: certificate-id })
                err-not-found
            ))
            (university-data (unwrap!
                (map-get? universities { university-id: (get university-id certificate-data) })
                err-invalid-university
            ))
        )
        ;; Validate endorsement conditions
        (asserts! (not (get is-revoked certificate-data)) err-certificate-revoked)
        (asserts! (get is-active university-data) err-invalid-university)
        (asserts!
            (is-none (map-get? certificate-endorsements {
                certificate-id: certificate-id,
                endorser: tx-sender,
            }))
            err-already-endorsed
        )
        
        ;; Add endorsement
        (map-set certificate-endorsements {
            certificate-id: certificate-id,
            endorser: tx-sender,
        } {
            organization-name: organization-name,
            endorser-role: endorser-role,
            endorsement-comment: endorsement-comment,
            endorsement-date: stacks-block-height,
            verified: false,
        })
        
        ;; Update endorsement count
        (let ((current-count (default-to u0
                (get count (map-get? endorsement-counts { certificate-id: certificate-id }))
            )))
            (map-set endorsement-counts { certificate-id: certificate-id } {
                count: (+ current-count u1),
            })
        )
        
        (ok true)
    )
)

(define-public (verify-endorsement
        (certificate-id uint)
        (endorser principal)
    )
    (let (
            (certificate-data (unwrap! (map-get? certificates { certificate-id: certificate-id })
                err-not-found
            ))
            (university-data (unwrap!
                (map-get? universities { university-id: (get university-id certificate-data) })
                err-invalid-university
            ))
            (endorsement-data (unwrap!
                (map-get? certificate-endorsements {
                    certificate-id: certificate-id,
                    endorser: endorser,
                })
                err-endorsement-not-found
            ))
        )
        ;; Only university admin can verify endorsements
        (asserts! (is-eq tx-sender (get admin university-data)) err-unauthorized)
        
        ;; Mark endorsement as verified
        (map-set certificate-endorsements {
            certificate-id: certificate-id,
            endorser: endorser,
        } (merge endorsement-data { verified: true }))
        
        (ok true)
    )
)

(define-public (remove-endorsement
        (certificate-id uint)
        (endorser principal)
    )
    (let (
            (certificate-data (unwrap! (map-get? certificates { certificate-id: certificate-id })
                err-not-found
            ))
            (endorsement-data (unwrap!
                (map-get? certificate-endorsements {
                    certificate-id: certificate-id,
                    endorser: endorser,
                })
                err-endorsement-not-found
            ))
        )
        ;; Only the endorser can remove their endorsement
        (asserts! (is-eq tx-sender endorser) err-unauthorized)
        
        ;; Remove endorsement
        (map-delete certificate-endorsements {
            certificate-id: certificate-id,
            endorser: endorser,
        })
        
        ;; Update endorsement count
        (let ((current-count (default-to u0
                (get count (map-get? endorsement-counts { certificate-id: certificate-id }))
            )))
            (map-set endorsement-counts { certificate-id: certificate-id } {
                count: (if (> current-count u0) (- current-count u1) u0),
            })
        )
        
        (ok true)
    )
)

(define-read-only (get-endorsement
        (certificate-id uint)
        (endorser principal)
    )
    (map-get? certificate-endorsements {
        certificate-id: certificate-id,
        endorser: endorser,
    })
)

(define-read-only (get-endorsement-count (certificate-id uint))
    (default-to u0
        (get count (map-get? endorsement-counts { certificate-id: certificate-id }))
    )
)

(define-read-only (is-endorsement-verified
        (certificate-id uint)
        (endorser principal)
    )
    (match (map-get? certificate-endorsements {
        certificate-id: certificate-id,
        endorser: endorser,
    })
        endorsement-data (some (get verified endorsement-data))
        (some false)
    )
)
