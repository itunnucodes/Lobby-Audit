;; Lobbying Transparency Smart Contract
;; This contract provides a transparent system for tracking lobbying activities,
;; expenditures, and ensuring public accountability in government interactions.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-invalid-period (err u106))
(define-constant err-report-not-submitted (err u107))
(define-constant err-already-registered (err u108))
(define-constant err-invalid-fee (err u109))
(define-constant err-invalid-threshold (err u110))
(define-constant err-invalid-id (err u111))
(define-constant err-invalid-quarter (err u112))
(define-constant err-invalid-year (err u113))

;; Data Variables
(define-data-var next-lobbyist-id uint u1)
(define-data-var next-activity-id uint u1)
(define-data-var next-expenditure-id uint u1)
(define-data-var registration-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var min-expenditure-threshold uint u500000) ;; 0.5 STX minimum reportable
(define-data-var reporting-period uint u2160) ;; ~15 days in blocks
(define-data-var contract-active bool true)

;; Data Maps
(define-map lobbyists
  { id: uint }
  {
    principal: principal,
    name: (string-ascii 100),
    organization: (string-ascii 100),
    contact-info: (string-ascii 200),
    registration-date: uint,
    status: (string-ascii 20), ;; "active", "suspended", "inactive"
    total-expenditures: uint,
    last-report-block: uint
  }
)

(define-map lobbyist-by-principal
  { principal: principal }
  { id: uint }
)

(define-map lobbying-activities
  { id: uint }
  {
    lobbyist-id: uint,
    target-official: (string-ascii 100),
    issue-description: (string-ascii 500),
    meeting-date: uint,
    duration-minutes: uint,
    activity-type: (string-ascii 50), ;; "meeting", "call", "email", "event"
    reported-at: uint,
    verified: bool
  }
)

(define-map expenditure-reports
  { id: uint }
  {
    lobbyist-id: uint,
    amount: uint,
    purpose: (string-ascii 200),
    recipient: (string-ascii 100),
    expenditure-date: uint,
    reported-at: uint,
    category: (string-ascii 50) ;; "meals", "gifts", "travel", "events", "other"
  }
)

(define-map quarterly-reports
  { lobbyist-id: uint, quarter: uint, year: uint }
  {
    total-expenditures: uint,
    activity-count: uint,
    submitted-at: uint,
    verified: bool
  }
)

(define-map authorized-verifiers
  { principal: principal }
  { authorized: bool }
)

;; Authorization functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-verifier (verifier principal))
  (default-to false (get authorized (map-get? authorized-verifiers { principal: verifier })))
)

(define-private (is-registered-lobbyist (lobbyist principal))
  (is-some (map-get? lobbyist-by-principal { principal: lobbyist }))
)

;; Validation functions
(define-private (is-valid-string (str (string-ascii 500)) (max-len uint))
  (and 
    (> (len str) u0)
    (<= (len str) max-len)
  )
)

(define-private (is-valid-amount (amount uint))
  (>= amount (var-get min-expenditure-threshold))
)

(define-private (is-contract-active)
  (var-get contract-active)
)

(define-private (is-valid-fee (fee uint))
  (and (>= fee u0) (<= fee u100000000)) ;; Max 100 STX
)

(define-private (is-valid-threshold (threshold uint))
  (and (>= threshold u0) (<= threshold u10000000)) ;; Max 10 STX
)

(define-private (is-valid-principal (principal-to-check principal))
  (not (is-eq principal-to-check 'ST000000000000000000002AMW42H))
)

(define-private (is-valid-lobbyist-id (id uint))
  (and (>= id u1) (< id (var-get next-lobbyist-id)))
)

(define-private (is-valid-activity-id (id uint))
  (and (>= id u1) (< id (var-get next-activity-id)))
)

(define-private (is-valid-quarter (quarter uint))
  (and (>= quarter u1) (<= quarter u4))
)

(define-private (is-valid-year (year uint))
  (and (>= year u2020) (<= year u2100))
)

(define-private (is-valid-expenditure-amount (amount uint))
  (and (> amount u0) (<= amount u1000000000000)) ;; Max 1M STX
)

(define-private (is-valid-activity-count (count uint))
  (<= count u10000) ;; Reasonable max activities per quarter
)

;; Administrative functions
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-valid-fee new-fee) err-invalid-fee)
    (ok (var-set registration-fee new-fee))
  )
)

(define-public (set-min-expenditure-threshold (new-threshold uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-valid-threshold new-threshold) err-invalid-threshold)
    (ok (var-set min-expenditure-threshold new-threshold))
  )
)

(define-public (set-reporting-period (new-period uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-period u0) err-invalid-period)
    (ok (var-set reporting-period new-period))
  )
)

(define-public (toggle-contract-status)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (var-set contract-active (not (var-get contract-active))))
  )
)

(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-valid-principal verifier) err-invalid-input)
    (ok (map-set authorized-verifiers { principal: verifier } { authorized: true }))
  )
)

(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-valid-principal verifier) err-invalid-input)
    (ok (map-set authorized-verifiers { principal: verifier } { authorized: false }))
  )
)

;; Lobbyist registration
(define-public (register-lobbyist 
  (name (string-ascii 100))
  (organization (string-ascii 100))
  (contact-info (string-ascii 200))
)
  (let (
    (lobbyist-id (var-get next-lobbyist-id))
    (current-block stacks-block-height)
  )
    (asserts! (is-contract-active) err-unauthorized)
    (asserts! (not (is-registered-lobbyist tx-sender)) err-already-registered)
    (asserts! (is-valid-string name u100) err-invalid-input)
    (asserts! (is-valid-string organization u100) err-invalid-input)
    (asserts! (is-valid-string contact-info u200) err-invalid-input)
    
    ;; Transfer registration fee
    (try! (stx-transfer? (var-get registration-fee) tx-sender contract-owner))
    
    ;; Register the lobbyist
    (map-set lobbyists
      { id: lobbyist-id }
      {
        principal: tx-sender,
        name: name,
        organization: organization,
        contact-info: contact-info,
        registration-date: current-block,
        status: "active",
        total-expenditures: u0,
        last-report-block: current-block
      }
    )
    
    (map-set lobbyist-by-principal
      { principal: tx-sender }
      { id: lobbyist-id }
    )
    
    (var-set next-lobbyist-id (+ lobbyist-id u1))
    (ok lobbyist-id)
  )
)

;; Update lobbyist information
(define-public (update-lobbyist-info
  (name (string-ascii 100))
  (organization (string-ascii 100))
  (contact-info (string-ascii 200))
)
  (let (
    (lobbyist-info (unwrap! (map-get? lobbyist-by-principal { principal: tx-sender }) err-not-found))
    (lobbyist-id (get id lobbyist-info))
    (current-lobbyist (unwrap! (map-get? lobbyists { id: lobbyist-id }) err-not-found))
  )
    (asserts! (is-contract-active) err-unauthorized)
    (asserts! (is-valid-string name u100) err-invalid-input)
    (asserts! (is-valid-string organization u100) err-invalid-input)
    (asserts! (is-valid-string contact-info u200) err-invalid-input)
    
    (ok (map-set lobbyists
      { id: lobbyist-id }
      (merge current-lobbyist {
        name: name,
        organization: organization,
        contact-info: contact-info
      })
    ))
  )
)

;; Report lobbying activity
(define-public (report-activity
  (target-official (string-ascii 100))
  (issue-description (string-ascii 500))
  (meeting-date uint)
  (duration-minutes uint)
  (activity-type (string-ascii 50))
)
  (let (
    (activity-id (var-get next-activity-id))
    (lobbyist-info (unwrap! (map-get? lobbyist-by-principal { principal: tx-sender }) err-not-found))
    (lobbyist-id (get id lobbyist-info))
    (current-block stacks-block-height)
  )
    (asserts! (is-contract-active) err-unauthorized)
    (asserts! (is-registered-lobbyist tx-sender) err-unauthorized)
    (asserts! (is-valid-string target-official u100) err-invalid-input)
    (asserts! (is-valid-string issue-description u500) err-invalid-input)
    (asserts! (is-valid-string activity-type u50) err-invalid-input)
    (asserts! (> duration-minutes u0) err-invalid-input)
    (asserts! (<= meeting-date current-block) err-invalid-input)
    
    (map-set lobbying-activities
      { id: activity-id }
      {
        lobbyist-id: lobbyist-id,
        target-official: target-official,
        issue-description: issue-description,
        meeting-date: meeting-date,
        duration-minutes: duration-minutes,
        activity-type: activity-type,
        reported-at: current-block,
        verified: false
      }
    )
    
    (var-set next-activity-id (+ activity-id u1))
    (ok activity-id)
  )
)

;; Report expenditure
(define-public (report-expenditure
  (amount uint)
  (purpose (string-ascii 200))
  (recipient (string-ascii 100))
  (expenditure-date uint)
  (category (string-ascii 50))
)
  (let (
    (expenditure-id (var-get next-expenditure-id))
    (lobbyist-info (unwrap! (map-get? lobbyist-by-principal { principal: tx-sender }) err-not-found))
    (lobbyist-id (get id lobbyist-info))
    (current-lobbyist (unwrap! (map-get? lobbyists { id: lobbyist-id }) err-not-found))
    (current-block stacks-block-height)
  )
    (asserts! (is-contract-active) err-unauthorized)
    (asserts! (is-registered-lobbyist tx-sender) err-unauthorized)
    (asserts! (is-valid-amount amount) err-invalid-amount)
    (asserts! (is-valid-string purpose u200) err-invalid-input)
    (asserts! (is-valid-string recipient u100) err-invalid-input)
    (asserts! (is-valid-string category u50) err-invalid-input)
    (asserts! (<= expenditure-date current-block) err-invalid-input)
    
    ;; Record expenditure
    (map-set expenditure-reports
      { id: expenditure-id }
      {
        lobbyist-id: lobbyist-id,
        amount: amount,
        purpose: purpose,
        recipient: recipient,
        expenditure-date: expenditure-date,
        reported-at: current-block,
        category: category
      }
    )
    
    ;; Update total expenditures for lobbyist
    (map-set lobbyists
      { id: lobbyist-id }
      (merge current-lobbyist {
        total-expenditures: (+ (get total-expenditures current-lobbyist) amount),
        last-report-block: current-block
      })
    )
    
    (var-set next-expenditure-id (+ expenditure-id u1))
    (ok expenditure-id)
  )
)

;; Submit quarterly report
(define-public (submit-quarterly-report
  (quarter uint)
  (year uint)
  (total-expenditures uint)
  (activity-count uint)
)
  (let (
    (lobbyist-info (unwrap! (map-get? lobbyist-by-principal { principal: tx-sender }) err-not-found))
    (lobbyist-id (get id lobbyist-info))
    (current-block stacks-block-height)
  )
    (asserts! (is-contract-active) err-unauthorized)
    (asserts! (is-registered-lobbyist tx-sender) err-unauthorized)
    (asserts! (is-valid-quarter quarter) err-invalid-quarter)
    (asserts! (is-valid-year year) err-invalid-year)
    (asserts! (is-valid-expenditure-amount total-expenditures) err-invalid-amount)
    (asserts! (is-valid-activity-count activity-count) err-invalid-input)
    
    (map-set quarterly-reports
      { lobbyist-id: lobbyist-id, quarter: quarter, year: year }
      {
        total-expenditures: total-expenditures,
        activity-count: activity-count,
        submitted-at: current-block,
        verified: false
      }
    )
    
    (ok true)
  )
)

;; Verification functions (for authorized verifiers)
(define-public (verify-activity (activity-id uint))
  (let (
    (activity (unwrap! (map-get? lobbying-activities { id: activity-id }) err-not-found))
  )
    (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
    (asserts! (is-valid-activity-id activity-id) err-invalid-id)
    
    (ok (map-set lobbying-activities
      { id: activity-id }
      (merge activity { verified: true })
    ))
  )
)

(define-public (verify-quarterly-report
  (lobbyist-id uint)
  (quarter uint)
  (year uint)
)
  (let (
    (report (unwrap! (map-get? quarterly-reports { lobbyist-id: lobbyist-id, quarter: quarter, year: year }) err-not-found))
  )
    (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
    (asserts! (is-valid-lobbyist-id lobbyist-id) err-invalid-id)
    (asserts! (is-valid-quarter quarter) err-invalid-quarter)
    (asserts! (is-valid-year year) err-invalid-year)
    
    (ok (map-set quarterly-reports
      { lobbyist-id: lobbyist-id, quarter: quarter, year: year }
      (merge report { verified: true })
    ))
  )
)

;; Suspend lobbyist (for non-compliance)
(define-public (suspend-lobbyist (lobbyist-id uint))
  (let (
    (lobbyist (unwrap! (map-get? lobbyists { id: lobbyist-id }) err-not-found))
  )
    (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
    (asserts! (is-valid-lobbyist-id lobbyist-id) err-invalid-id)
    
    (ok (map-set lobbyists
      { id: lobbyist-id }
      (merge lobbyist { status: "suspended" })
    ))
  )
)

;; Reactivate lobbyist
(define-public (reactivate-lobbyist (lobbyist-id uint))
  (let (
    (lobbyist (unwrap! (map-get? lobbyists { id: lobbyist-id }) err-not-found))
  )
    (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
    (asserts! (is-valid-lobbyist-id lobbyist-id) err-invalid-id)
    
    (ok (map-set lobbyists
      { id: lobbyist-id }
      (merge lobbyist { status: "active" })
    ))
  )
)

;; Read-only functions
(define-read-only (get-lobbyist (lobbyist-id uint))
  (map-get? lobbyists { id: lobbyist-id })
)

(define-read-only (get-lobbyist-by-principal (lobbyist principal))
  (match (map-get? lobbyist-by-principal { principal: lobbyist })
    lobbyist-info (map-get? lobbyists { id: (get id lobbyist-info) })
    none
  )
)

(define-read-only (get-activity (activity-id uint))
  (map-get? lobbying-activities { id: activity-id })
)

(define-read-only (get-expenditure (expenditure-id uint))
  (map-get? expenditure-reports { id: expenditure-id })
)

(define-read-only (get-quarterly-report
  (lobbyist-id uint)
  (quarter uint)
  (year uint)
)
  (map-get? quarterly-reports { lobbyist-id: lobbyist-id, quarter: quarter, year: year })
)

(define-read-only (is-verifier-authorized (verifier principal))
  (is-authorized-verifier verifier)
)

(define-read-only (get-contract-info)
  {
    registration-fee: (var-get registration-fee),
    min-expenditure-threshold: (var-get min-expenditure-threshold),
    reporting-period: (var-get reporting-period),
    contract-active: (var-get contract-active),
    next-lobbyist-id: (var-get next-lobbyist-id),
    next-activity-id: (var-get next-activity-id),
    next-expenditure-id: (var-get next-expenditure-id)
  }
)

(define-read-only (check-compliance (lobbyist-id uint))
  (let (
    (lobbyist (unwrap! (map-get? lobbyists { id: lobbyist-id }) (err u404)))
    (current-block stacks-block-height)
    (last-report (get last-report-block lobbyist))
    (reporting-period-blocks (var-get reporting-period))
  )
    (ok {
      status: (get status lobbyist),
      days-since-last-report: (- current-block last-report),
      compliant: (<= (- current-block last-report) reporting-period-blocks),
      total-expenditures: (get total-expenditures lobbyist)
    })
  )
)

;; Emergency functions
(define-public (emergency-withdraw)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (as-contract (stx-transfer? (stx-get-balance tx-sender) tx-sender contract-owner))
  )
)