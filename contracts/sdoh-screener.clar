(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-patient-not-found (err u102))

(define-data-var patient-counter uint u0)

(define-map screening-programs
  { program-id: uint }
  {
    provider: principal,
    program-name: (string-ascii 50),
    patients-screened: uint,
    assessments-completed: uint,
    referrals-made: uint
  }
)

(define-map patient-assessments
  { patient-id: uint }
  {
    program-id: uint,
    screening-date: uint,
    housing-status: (string-ascii 20),
    food-security: (string-ascii 20),
    transportation-access: (string-ascii 20),
    healthcare-literacy: (string-ascii 20)
  }
)

(define-map resource-referrals
  { patient-id: uint, resource-id: uint }
  {
    resource-category: (string-ascii 40),
    provider-name: (string-ascii 50),
    referral-date: uint,
    contact-status: (string-ascii 15)
  }
)

(define-map community-partnerships
  { program-id: uint, partner-id: uint }
  {
    organization-name: (string-ascii 50),
    service-area: (string-ascii 40),
    coordination-status: (string-ascii 20)
  }
)

(define-map outcome-measurements
  { patient-id: uint, measurement-id: uint }
  {
    measurement-type: (string-ascii 30),
    baseline-value: uint,
    follow-up-value: uint,
    measurement-date: uint
  }
)

(define-public (create-screening-program
  (program-name (string-ascii 50)))
  (let ((program-id (var-get patient-counter)))
    (map-set screening-programs
      { program-id: program-id }
      {
        provider: tx-sender,
        program-name: program-name,
        patients-screened: u0,
        assessments-completed: u0,
        referrals-made: u0
      }
    )
    (var-set patient-counter (+ program-id u1))
    (ok program-id)
  )
)

(define-public (screen-patient
  (patient-id uint)
  (program-id uint)
  (housing (string-ascii 20))
  (food (string-ascii 20))
  (transport (string-ascii 20))
  (literacy (string-ascii 20)))
  (let ((program (map-get? screening-programs { program-id: program-id })))
    (asserts! (is-some program) err-patient-not-found)
    (asserts! (is-eq tx-sender (get provider (unwrap-panic program))) err-unauthorized)
    (map-set patient-assessments
      { patient-id: patient-id }
      {
        program-id: program-id,
        screening-date: burn-block-height,
        housing-status: housing,
        food-security: food,
        transportation-access: transport,
        healthcare-literacy: literacy
      }
    )
    (ok true)
  )
)

(define-public (make-referral
  (patient-id uint)
  (resource-id uint)
  (category (string-ascii 40))
  (provider-name (string-ascii 50)))
  (let ((assessment (map-get? patient-assessments { patient-id: patient-id }))
        (program (map-get? screening-programs { program-id: (get program-id (unwrap-panic assessment)) })))
    (asserts! (is-some assessment) err-patient-not-found)
    (asserts! (is-some program) err-patient-not-found)
    (asserts! (is-eq tx-sender (get provider (unwrap-panic program))) err-unauthorized)
    (map-set resource-referrals
      { patient-id: patient-id, resource-id: resource-id }
      {
        resource-category: category,
        provider-name: provider-name,
        referral-date: burn-block-height,
        contact-status: "pending"
      }
    )
    (ok true)
  )
)

(define-public (establish-partnership
  (program-id uint)
  (partner-id uint)
  (org-name (string-ascii 50))
  (service-area (string-ascii 40)))
  (let ((program (map-get? screening-programs { program-id: program-id })))
    (asserts! (is-some program) err-patient-not-found)
    (asserts! (is-eq tx-sender (get provider (unwrap-panic program))) err-unauthorized)
    (map-set community-partnerships
      { program-id: program-id, partner-id: partner-id }
      {
        organization-name: org-name,
        service-area: service-area,
        coordination-status: "active"
      }
    )
    (ok true)
  )
)

(define-public (record-outcome
  (patient-id uint)
  (measurement-id uint)
  (measure-type (string-ascii 30))
  (baseline uint)
  (follow-up uint))
  (let ((assessment (map-get? patient-assessments { patient-id: patient-id }))
        (program (map-get? screening-programs { program-id: (get program-id (unwrap-panic assessment)) })))
    (asserts! (is-some assessment) err-patient-not-found)
    (asserts! (is-some program) err-patient-not-found)
    (asserts! (is-eq tx-sender (get provider (unwrap-panic program))) err-unauthorized)
    (map-set outcome-measurements
      { patient-id: patient-id, measurement-id: measurement-id }
      {
        measurement-type: measure-type,
        baseline-value: baseline,
        follow-up-value: follow-up,
        measurement-date: burn-block-height
      }
    )
    (ok true)
  )
)

(define-read-only (get-program (program-id uint))
  (map-get? screening-programs { program-id: program-id })
)

(define-read-only (get-assessment (patient-id uint))
  (map-get? patient-assessments { patient-id: patient-id })
)

(define-read-only (get-referral (patient-id uint) (resource-id uint))
  (map-get? resource-referrals { patient-id: patient-id, resource-id: resource-id })
)
