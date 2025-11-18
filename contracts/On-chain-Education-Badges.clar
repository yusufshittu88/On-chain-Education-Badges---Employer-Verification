(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSTITUTION_NOT_FOUND (err u101))
(define-constant ERR_BADGE_NOT_FOUND (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_PARAMS (err u104))

(define-constant ERR_EMPLOYER_NOT_FOUND (err u105))
(define-constant ERR_VERIFICATION_NOT_FOUND (err u106))

(define-data-var next-employer-id uint u1)
(define-data-var next-verification-id uint u1)

(define-data-var next-institution-id uint u1)
(define-data-var next-badge-id uint u1)

(define-map institutions 
  { institution-id: uint }
  {
    name: (string-ascii 100),
    wallet: principal,
    verified: bool,
    created-at: uint
  }
)

(define-map institution-admins
  { institution-id: uint, admin: principal }
  { authorized: bool }
)

(define-map badges
  { badge-id: uint }
  {
    institution-id: uint,
    student: principal,
    course-name: (string-ascii 100),
    course-code: (string-ascii 20),
    completion-date: uint,
    grade: (string-ascii 10),
    credits: uint,
    ipfs-hash: (string-ascii 100),
    verified: bool,
    issued-at: uint
  }
)

(define-map student-badges
  { student: principal, badge-id: uint }
  { active: bool }
)

(define-map institution-students
  { institution-id: uint, student: principal }
  { enrolled: bool }
)

(define-read-only (get-institution (institution-id uint))
  (map-get? institutions { institution-id: institution-id })
)

(define-read-only (get-badge (badge-id uint))
  (map-get? badges { badge-id: badge-id })
)

(define-read-only (is-institution-admin (institution-id uint) (admin principal))
  (default-to false (get authorized (map-get? institution-admins { institution-id: institution-id, admin: admin })))
)

(define-read-only (get-student-badge (student principal) (badge-id uint))
  (map-get? student-badges { student: student, badge-id: badge-id })
)

(define-read-only (verify-badge (badge-id uint))
  (match (map-get? badges { badge-id: badge-id })
    badge (and (get verified badge) 
               (match (map-get? institutions { institution-id: (get institution-id badge) })
                 institution (get verified institution)
                 false))
    false
  )
)

(define-read-only (get-next-institution-id)
  (var-get next-institution-id)
)

(define-read-only (get-next-badge-id)
  (var-get next-badge-id)
)

(define-public (register-institution (name (string-ascii 100)) (wallet principal))
  (let ((institution-id (var-get next-institution-id)))
    (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
    (map-set institutions 
      { institution-id: institution-id }
      {
        name: name,
        wallet: wallet,
        verified: false,
        created-at: stacks-block-height
      }
    )
    (map-set institution-admins
      { institution-id: institution-id, admin: wallet }
      { authorized: true }
    )
    (var-set next-institution-id (+ institution-id u1))
    (ok institution-id)
  )
)

(define-public (verify-institution (institution-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? institutions { institution-id: institution-id })) ERR_INSTITUTION_NOT_FOUND)
    (map-set institutions 
      { institution-id: institution-id }
      (merge (unwrap-panic (map-get? institutions { institution-id: institution-id }))
             { verified: true })
    )
    (ok true)
  )
)

(define-public (add-institution-admin (institution-id uint) (admin principal))
  (begin
    (asserts! (is-institution-admin institution-id tx-sender) ERR_NOT_AUTHORIZED)
    (map-set institution-admins
      { institution-id: institution-id, admin: admin }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (enroll-student (institution-id uint) (student principal))
  (begin
    (asserts! (is-institution-admin institution-id tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? institutions { institution-id: institution-id })) ERR_INSTITUTION_NOT_FOUND)
    (map-set institution-students
      { institution-id: institution-id, student: student }
      { enrolled: true }
    )
    (ok true)
  )
)

(define-public (issue-badge 
  (institution-id uint)
  (student principal)
  (course-name (string-ascii 100))
  (course-code (string-ascii 20))
  (completion-date uint)
  (grade (string-ascii 10))
  (credits uint)
  (ipfs-hash (string-ascii 100))
)
  (let ((badge-id (var-get next-badge-id))
        (current-height stacks-block-height))
    (asserts! (is-institution-admin institution-id tx-sender) ERR_NOT_AUTHORIZED)
    (asserts! (> (len course-name) u0) ERR_INVALID_PARAMS)
    (asserts! (> (len course-code) u0) ERR_INVALID_PARAMS)
    (asserts! (> credits u0) ERR_INVALID_PARAMS)
    (map-set badges
      { badge-id: badge-id }
      {
        institution-id: institution-id,
        student: student,
        course-name: course-name,
        course-code: course-code,
        completion-date: completion-date,
        grade: grade,
        credits: credits,
        ipfs-hash: ipfs-hash,
        verified: true,
        issued-at: current-height
      }
    )
    (map-set student-badges
      { student: student, badge-id: badge-id }
      { active: true }
    )
    (var-set next-badge-id (+ badge-id u1))
    (ok badge-id)
  )
)

(define-public (revoke-badge (badge-id uint))
  (begin
    (asserts! (is-some (map-get? badges { badge-id: badge-id })) ERR_BADGE_NOT_FOUND)
    (let ((badge (unwrap-panic (map-get? badges { badge-id: badge-id }))))
      (asserts! (is-institution-admin (get institution-id badge) tx-sender) ERR_NOT_AUTHORIZED)
      (map-set badges
        { badge-id: badge-id }
        (merge badge { verified: false })
      )
      (map-set student-badges
        { student: (get student badge), badge-id: badge-id }
        { active: false }
      )
      (ok true)
    )
  )
)


(define-read-only (batch-verify-badges (badge-ids (list 20 uint)))
  (map verify-badge badge-ids)
)

(define-read-only (get-institution-badge-count (institution-id uint))
  (let ((institution (map-get? institutions { institution-id: institution-id })))
    (if (is-some institution)
      (ok (fold count-institution-badges (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) 
        { institution-id: institution-id, count: u0 }))
      ERR_INSTITUTION_NOT_FOUND))
)

(define-private (count-institution-badges (badge-id uint) (context { institution-id: uint, count: uint }))
  (let ((badge (map-get? badges { badge-id: badge-id })))
    (if (and (is-some badge) 
             (is-eq (get institution-id (unwrap-panic badge)) (get institution-id context)))
      { institution-id: (get institution-id context), count: (+ (get count context) u1) }
      context))
)

(define-read-only (get-student-credentials (student principal))
  (ok { 
    wallet: student,
    badge-count: (fold count-student-badges (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) 
      { student: student, count: u0 }),
    verified: true
  })
)

(define-private (count-student-badges (badge-id uint) (context { student: principal, count: uint }))
  (let ((student-badge (map-get? student-badges { student: (get student context), badge-id: badge-id })))
    (if (and (is-some student-badge) (get active (unwrap-panic student-badge)))
      { student: (get student context), count: (+ (get count context) u1) }
      context))
)

(define-read-only (get-badge-authenticity-score (badge-id uint))
  (match (map-get? badges { badge-id: badge-id })
    badge (let (
      (institution (map-get? institutions { institution-id: (get institution-id badge) }))
      (student-badge (map-get? student-badges { student: (get student badge), badge-id: badge-id })))
      (ok {
        badge-verified: (get verified badge),
        institution-verified: (if (is-some institution) (get verified (unwrap-panic institution)) false),
        badge-active: (if (is-some student-badge) (get active (unwrap-panic student-badge)) false),
        authenticity-score: (if (and (get verified badge) 
                                     (is-some institution)
                                     (get verified (unwrap-panic institution))
                                     (is-some student-badge)
                                     (get active (unwrap-panic student-badge)))
                                u100
                                (if (get verified badge) u50 u0))
      }))
    ERR_BADGE_NOT_FOUND)
)

(define-read-only (check-cross-institution-credentials (student principal) (institution-ids (list 10 uint)))
  (ok (map check-student-institution-link
    (map build-student-institution-tuple institution-ids)))
)

(define-private (build-student-institution-tuple (institution-id uint))
  { institution-id: institution-id }
)

(define-private (check-student-institution-link (institution-data { institution-id: uint }))
  (let ((enrollment (map-get? institution-students 
    { institution-id: (get institution-id institution-data), student: tx-sender })))
    {
      institution-id: (get institution-id institution-data),
      enrolled: (if (is-some enrollment) (get enrolled (unwrap-panic enrollment)) false)
    })
)

(define-map employers
  { employer-id: uint }
  {
    name: (string-ascii 100),
    wallet: principal,
    total-verifications: uint,
    registered-at: uint
  }
)

(define-map employer-wallets
  { wallet: principal }
  { employer-id: uint }
)

(define-map verification-history
  { verification-id: uint }
  {
    employer-id: uint,
    badge-id: uint,
    verified-at: uint,
    result: bool
  }
)

(define-map badge-verification-count
  { badge-id: uint }
  { count: uint }
)

(define-public (register-employer (name (string-ascii 100)))
  (let ((employer-id (var-get next-employer-id))
        (existing-employer (map-get? employer-wallets { wallet: tx-sender })))
    (asserts! (is-none existing-employer) ERR_ALREADY_EXISTS)
    (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
    (map-set employers
      { employer-id: employer-id }
      {
        name: name,
        wallet: tx-sender,
        total-verifications: u0,
        registered-at: stacks-block-height
      }
    )
    (map-set employer-wallets { wallet: tx-sender } { employer-id: employer-id })
    (var-set next-employer-id (+ employer-id u1))
    (ok employer-id)
  )
)

(define-public (record-verification (badge-id uint))
  (let ((employer-wallet (map-get? employer-wallets { wallet: tx-sender }))
        (verification-id (var-get next-verification-id))
        (verification-result (verify-badge badge-id)))
    (asserts! (is-some employer-wallet) ERR_EMPLOYER_NOT_FOUND)
    (asserts! (is-some (map-get? badges { badge-id: badge-id })) ERR_BADGE_NOT_FOUND)
    (let ((employer-id (get employer-id (unwrap-panic employer-wallet)))
          (employer-data (unwrap-panic (map-get? employers { employer-id: (get employer-id (unwrap-panic employer-wallet)) }))))
      (map-set verification-history
        { verification-id: verification-id }
        {
          employer-id: employer-id,
          badge-id: badge-id,
          verified-at: stacks-block-height,
          result: verification-result
        }
      )
      (map-set employers
        { employer-id: employer-id }
        (merge employer-data { total-verifications: (+ (get total-verifications employer-data) u1) })
      )
      (map-set badge-verification-count
        { badge-id: badge-id }
        { count: (+ (default-to u0 (get count (map-get? badge-verification-count { badge-id: badge-id }))) u1) }
      )
      (var-set next-verification-id (+ verification-id u1))
      (ok { verification-id: verification-id, result: verification-result })
    )
  )
)

(define-read-only (get-employer (employer-id uint))
  (map-get? employers { employer-id: employer-id })
)

(define-read-only (get-employer-by-wallet (wallet principal))
  (match (map-get? employer-wallets { wallet: wallet })
    employer-wallet (map-get? employers { employer-id: (get employer-id employer-wallet) })
    none
  )
)

(define-read-only (get-badge-verification-count (badge-id uint))
  (default-to u0 (get count (map-get? badge-verification-count { badge-id: badge-id })))
)