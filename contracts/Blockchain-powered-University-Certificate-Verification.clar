(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-university (err u104))
(define-constant err-certificate-revoked (err u105))
(define-constant err-invalid-student (err u106))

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

;; ===============================================
;; CERTIFICATE ANALYTICS & REPORTING FEATURE
;; ===============================================

;; New error constants for analytics feature
(define-constant err-invalid-date-range (err u107))
(define-constant err-analytics-unavailable (err u108))

;; Data structures for analytics
(define-map university-stats
    { university-id: uint }
    {
        total-issued: uint,
        total-revoked: uint,
        last-issued: uint,
        degrees-count: (list 10 { degree: (string-ascii 100), count: uint })
    }
)

(define-map monthly-analytics
    { 
        university-id: uint,
        year: uint,
        month: uint
    }
    {
        certificates-issued: uint,
        certificates-revoked: uint,
        unique-degrees: uint
    }
)

(define-map degree-popularity
    { degree: (string-ascii 100) }
    { total-issued: uint }
)

;; Analytics functions
(define-read-only (get-university-analytics (university-id uint))
    (let (
        (university-data (unwrap! (map-get? universities { university-id: university-id })
            err-not-found))
        (stats-data (default-to 
            {
                total-issued: u0,
                total-revoked: u0,
                last-issued: u0,
                degrees-count: (list)
            }
            (map-get? university-stats { university-id: university-id })
        ))
    )
        (ok {
            university-name: (get name university-data),
            university-active: (get is-active university-data),
            total-certificates-issued: (get total-issued stats-data),
            total-certificates-revoked: (get total-revoked stats-data),
            last-certificate-issued: (get last-issued stats-data),
            popular-degrees: (get degrees-count stats-data)
        })
    )
)

(define-read-only (get-monthly-report 
        (university-id uint)
        (year uint)
        (month uint)
    )
    (let (
        (monthly-data (default-to
            {
                certificates-issued: u0,
                certificates-revoked: u0,
                unique-degrees: u0
            }
            (map-get? monthly-analytics {
                university-id: university-id,
                year: year,
                month: month
            })
        ))
    )
        (asserts! (and (>= month u1) (<= month u12)) err-invalid-date-range)
        (asserts! (>= year u2020) err-invalid-date-range)
        (ok {
            period: { year: year, month: month },
            issued-count: (get certificates-issued monthly-data),
            revoked-count: (get certificates-revoked monthly-data),
            unique-degree-types: (get unique-degrees monthly-data)
        })
    )
)

(define-read-only (get-global-degree-stats)
    (ok {
        total-universities: (- (var-get next-university-id) u1),
        total-certificates: (- (var-get next-certificate-id) u1),
        contract-deployment: stacks-block-height
    })
)

(define-read-only (get-degree-popularity (degree (string-ascii 100)))
    (let (
        (degree-data (default-to
            { total-issued: u0 }
            (map-get? degree-popularity { degree: degree })
        ))
    )
        (ok {
            degree-name: degree,
            total-certificates: (get total-issued degree-data)
        })
    )
)

;; Certificate verification with analytics tracking
(define-read-only (verify-certificate-with-analytics (certificate-id uint))
    (let (
        (cert-result (get-certificate certificate-id))
        (verification-time stacks-block-height)
    )
        (match cert-result
            certificate-data
            (match (get-university (get university-id certificate-data))
                university-data
                (let (
                    (is-valid (and
                        (not (get is-revoked certificate-data))
                        (get is-active university-data)
                    ))
                )
                    (ok {
                        valid: is-valid,
                        student-name: (get student-name certificate-data),
                        degree: (get degree certificate-data),
                        university-name: (get name university-data),
                        issued-date: (get issued-at certificate-data),
                        graduation-date: (get graduation-date certificate-data),
                        verification-timestamp: verification-time
                    })
                )
                (ok {
                    valid: false,
                    student-name: "",
                    degree: "",
                    university-name: "Unknown",
                    issued-date: u0,
                    graduation-date: u0,
                    verification-timestamp: verification-time
                })
            )
            (ok {
                valid: false,
                student-name: "",
                degree: "",
                university-name: "Unknown",
                issued-date: u0,
                graduation-date: u0,
                verification-timestamp: verification-time
            })
        )
    )
)

;; Batch analytics for multiple universities
(define-read-only (get-multi-university-summary (university-ids (list 5 uint)))
    (let (
        (results (map get-university-quick-stats university-ids))
    )
        (ok results)
    )
)

(define-private (get-university-quick-stats (university-id uint))
    (match (map-get? universities { university-id: university-id })
        university-data
        (let (
            (stats (default-to
                {
                    total-issued: u0,
                    total-revoked: u0,
                    last-issued: u0,
                    degrees-count: (list)
                }
                (map-get? university-stats { university-id: university-id })
            ))
        )
            {
                id: university-id,
                name: (get name university-data),
                active: (get is-active university-data),
                certificates: (get total-issued stats)
            }
        )
        {
            id: university-id,
            name: "Unknown",
            active: false,
            certificates: u0
        }
    )
)

;; Enhanced certificate search by student with analytics
(define-read-only (get-student-certificate-summary
        (student principal)
        (university-id uint)
    )
    (let (
        (student-certs (default-to 
            { certificate-ids: (list) }
            (map-get? student-certificates {
                student: student,
                university-id: university-id
            })
        ))
        (cert-ids (get certificate-ids student-certs))
    )
        (ok {
            student-address: student,
            university-id: university-id,
            total-certificates: (len cert-ids),
            certificate-ids: cert-ids,
            summary-generated: stacks-block-height
        })
    )
)
