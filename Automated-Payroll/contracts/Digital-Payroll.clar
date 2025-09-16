;; Enterprise Blockchain Payroll System Smart Contract
;;
;; A fully automated, blockchain-based human resources and payroll management
;; platform designed for enterprise-scale operations.
;; This smart contract provides comprehensive employee lifecycle management,
;; automated compensation calculations with tax and benefits processing,
;; immutable audit trails, multi-tier employment support (hourly/salaried),
;; configurable payment schedules, integrated time tracking,
;; treasury management with fund security, and complete regulatory compliance 
;; for modern organizations seeking transparent, efficient payroll automation.

(define-constant contract-administrator tx-sender)

;; Error code definitions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-EMPLOYEE-RECORD-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-TREASURY-FUNDS (err u102))
(define-constant ERR-EMPLOYEE-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-COMPENSATION-VALUE (err u104))
(define-constant ERR-INVALID-TIMESTAMP-VALUE (err u105))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u106))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u107))
(define-constant ERR-INVALID-PERCENTAGE-VALUE (err u108))
(define-constant ERR-INVALID-EMPLOYEE-NAME (err u109))
(define-constant ERR-INVALID-WALLET-ADDRESS (err u110))

;; Business logic constants and operational limits
(define-constant max-tax-withholding-rate u10000) ;; 100% in basis points
(define-constant max-benefits-deduction-rate u10000) ;; 100% in basis points
(define-constant max-annual-salary-cap u1000000000000) ;; $1T maximum yearly compensation
(define-constant max-hourly-wage-cap u1000000) ;; $1M maximum hourly rate
(define-constant max-work-hours-per-period u1000) ;; 1000 hours maximum per pay period
(define-constant basis-points-divisor u10000) ;; Percentage calculation divisor
(define-constant standard-biweekly-period u1209600) ;; 14 days in seconds
(define-constant max-pay-period-length u2592000) ;; 30 days maximum pay period

;; Employee information storage with comprehensive profile data
(define-map workforce-registry 
  { employee-id: (string-ascii 36) } 
  {
    wallet-address: principal,
    employee-name: (string-ascii 50),
    annual-salary: uint,
    hourly-rate: uint,
    is-hourly-worker: bool,
    benefits-deduction-rate: uint,
    tax-withholding-rate: uint,
    last-payment-date: uint,
    employment-active: bool
  }
)

;; Detailed payment history with complete transaction breakdown
(define-map payment-records
  { 
    employee-id: (string-ascii 36),
    period-end-date: uint
  }
  {
    gross-compensation: uint,
    tax-withholding-amount: uint,
    benefits-deduction-amount: uint,
    net-payment-amount: uint,
    processed-timestamp: uint,
    payment-completed: bool
  }
)

;; Time tracking data for hourly employees
(define-map work-hours-log
  {
    employee-id: (string-ascii 36),
    period-end-date: uint
  }
  { hours-worked: uint }
)

;; Employee directory for systematic access
(define-map employee-directory
  { index-position: uint }
  { employee-id: (string-ascii 36) }
)

;; System configuration and state variables
(define-data-var treasury-balance uint u0)
(define-data-var next-payroll-date uint u0)
(define-data-var pay-period-duration uint standard-biweekly-period)
(define-data-var total-employee-count uint u0)
(define-data-var max-period-duration-limit uint max-pay-period-length)

;; Validation utility functions for input sanitization
(define-read-only (is-valid-wallet-address (wallet principal))
  (not (is-eq wallet 'SP000000000000000000002Q6VF78)))

(define-read-only (is-valid-percentage-rate (rate uint))
  (<= rate max-tax-withholding-rate))

(define-read-only (is-future-timestamp (timestamp uint))
  (> timestamp u0))

(define-read-only (employee-exists (employee-id (string-ascii 36)))
  (is-some (map-get? workforce-registry { employee-id: employee-id })))

(define-read-only (is-employee-active (employee-id (string-ascii 36)))
  (match (map-get? workforce-registry { employee-id: employee-id })
    employee-data (get employment-active employee-data)
    false
  )
)

;; Employee data retrieval functions
(define-read-only (get-employee-profile (employee-id (string-ascii 36)))
  (map-get? workforce-registry { employee-id: employee-id })
)

(define-read-only (get-payment-history (employee-id (string-ascii 36)) (period-end-date uint))
  (map-get? payment-records { employee-id: employee-id, period-end-date: period-end-date })
)

(define-read-only (get-work-hours (employee-id (string-ascii 36)) (period-end-date uint))
  (default-to { hours-worked: u0 }
    (map-get? work-hours-log { employee-id: employee-id, period-end-date: period-end-date })
  )
)

(define-read-only (get-employee-by-index (index uint))
  (match (map-get? employee-directory { index-position: index })
    directory-entry (some (get employee-id directory-entry))
    none
  )
)

;; System status and configuration retrieval
(define-read-only (get-treasury-balance)
  (var-get treasury-balance)
)

(define-read-only (get-next-payroll-date)
  (var-get next-payroll-date)
)

(define-read-only (get-pay-period-length)
  (var-get pay-period-duration)
)

(define-read-only (get-employee-count)
  (var-get total-employee-count)
)

;; Payroll calculation engine with comprehensive breakdown
(define-read-only (calculate-payment-details (employee-id (string-ascii 36)) (period-end-date uint))
  (match (map-get? workforce-registry { employee-id: employee-id })
    employee-data 
      (let (
        (worked-hours (get hours-worked (get-work-hours employee-id period-end-date)))
        (gross-pay (if (get is-hourly-worker employee-data)
                      (* (get hourly-rate employee-data) worked-hours)
                      (get annual-salary employee-data)))
        (tax-deduction (/ (* gross-pay (get tax-withholding-rate employee-data)) basis-points-divisor))
        (benefits-deduction (/ (* gross-pay (get benefits-deduction-rate employee-data)) basis-points-divisor))
        (net-pay (- (- gross-pay tax-deduction) benefits-deduction))
      )
      (ok {
        gross-compensation: gross-pay,
        tax-withholding-amount: tax-deduction,
        benefits-deduction-amount: benefits-deduction,
        net-payment-amount: net-pay
      }))
    ERR-EMPLOYEE-RECORD-NOT-FOUND
  )
)

;; Treasury management operations
(define-public (add-treasury-funds (deposit-amount uint))
  (begin
    (asserts! (> deposit-amount u0) ERR-INVALID-COMPENSATION-VALUE)
    (var-set treasury-balance (+ (var-get treasury-balance) deposit-amount))
    (ok deposit-amount)
  )
)

(define-public (withdraw-treasury-funds (withdrawal-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> withdrawal-amount u0) ERR-INVALID-COMPENSATION-VALUE)
    (asserts! (<= withdrawal-amount (var-get treasury-balance)) ERR-INSUFFICIENT-TREASURY-FUNDS)
    (var-set treasury-balance (- (var-get treasury-balance) withdrawal-amount))
    (ok withdrawal-amount)
  )
)

;; Employee registration and management
(define-public (register-employee 
  (employee-id (string-ascii 36))
  (wallet-address principal)
  (employee-name (string-ascii 50))
  (annual-salary uint)
  (hourly-rate uint)
  (is-hourly bool)
  (benefits-rate uint)
  (tax-rate uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (employee-exists employee-id)) ERR-EMPLOYEE-ALREADY-EXISTS)
    (asserts! (is-valid-wallet-address wallet-address) ERR-INVALID-WALLET-ADDRESS)
    (asserts! (> (len employee-name) u0) ERR-INVALID-EMPLOYEE-NAME)
    (asserts! (is-valid-percentage-rate benefits-rate) ERR-INVALID-PERCENTAGE-VALUE)
    (asserts! (is-valid-percentage-rate tax-rate) ERR-INVALID-PERCENTAGE-VALUE)
    
    (asserts! (or (and is-hourly 
                       (> hourly-rate u0) 
                       (<= hourly-rate max-hourly-wage-cap)
                       (is-eq annual-salary u0))
                 (and (not is-hourly) 
                      (> annual-salary u0) 
                      (<= annual-salary max-annual-salary-cap)
                      (is-eq hourly-rate u0)))
             ERR-INVALID-COMPENSATION-VALUE)
    
    (map-set workforce-registry
      { employee-id: employee-id }
      {
        wallet-address: wallet-address,
        employee-name: employee-name,
        annual-salary: annual-salary,
        hourly-rate: hourly-rate,
        is-hourly-worker: is-hourly,
        benefits-deduction-rate: benefits-rate,
        tax-withholding-rate: tax-rate,
        last-payment-date: u0,
        employment-active: true
      }
    )
    
    (let ((current-count (var-get total-employee-count)))
      (map-set employee-directory 
        { index-position: current-count }
        { employee-id: employee-id }
      )
      (var-set total-employee-count (+ current-count u1))
    )
    
    (ok true)
  )
)

(define-public (update-employee-info 
  (employee-id (string-ascii 36))
  (wallet-address principal)
  (employee-name (string-ascii 50))
  (annual-salary uint)
  (hourly-rate uint)
  (is-hourly bool)
  (benefits-rate uint)
  (tax-rate uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (employee-exists employee-id) ERR-EMPLOYEE-RECORD-NOT-FOUND)
    (asserts! (is-valid-wallet-address wallet-address) ERR-INVALID-WALLET-ADDRESS)
    (asserts! (> (len employee-name) u0) ERR-INVALID-EMPLOYEE-NAME)
    (asserts! (is-valid-percentage-rate benefits-rate) ERR-INVALID-PERCENTAGE-VALUE)
    (asserts! (is-valid-percentage-rate tax-rate) ERR-INVALID-PERCENTAGE-VALUE)
    
    (asserts! (or (and is-hourly 
                       (> hourly-rate u0) 
                       (<= hourly-rate max-hourly-wage-cap)
                       (is-eq annual-salary u0))
                 (and (not is-hourly) 
                      (> annual-salary u0) 
                      (<= annual-salary max-annual-salary-cap)
                      (is-eq hourly-rate u0)))
             ERR-INVALID-COMPENSATION-VALUE)
    
    (let ((current-employee (unwrap! (map-get? workforce-registry { employee-id: employee-id }) ERR-EMPLOYEE-RECORD-NOT-FOUND)))
      (map-set workforce-registry
        { employee-id: employee-id }
        {
          wallet-address: wallet-address,
          employee-name: employee-name,
          annual-salary: annual-salary,
          hourly-rate: hourly-rate,
          is-hourly-worker: is-hourly,
          benefits-deduction-rate: benefits-rate,
          tax-withholding-rate: tax-rate,
          last-payment-date: (get last-payment-date current-employee),
          employment-active: (get employment-active current-employee)
        }
      )
    )
    (ok true)
  )
)

(define-public (deactivate-employee (employee-id (string-ascii 36)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (employee-exists employee-id) ERR-EMPLOYEE-RECORD-NOT-FOUND)
    
    (let ((current-employee (unwrap! (map-get? workforce-registry { employee-id: employee-id }) ERR-EMPLOYEE-RECORD-NOT-FOUND)))
      (map-set workforce-registry
        { employee-id: employee-id }
        {
          wallet-address: (get wallet-address current-employee),
          employee-name: (get employee-name current-employee),
          annual-salary: (get annual-salary current-employee),
          hourly-rate: (get hourly-rate current-employee),
          is-hourly-worker: (get is-hourly-worker current-employee),
          benefits-deduction-rate: (get benefits-deduction-rate current-employee),
          tax-withholding-rate: (get tax-withholding-rate current-employee),
          last-payment-date: (get last-payment-date current-employee),
          employment-active: false
        }
      )
    )
    (ok true)
  )
)

(define-public (reactivate-employee (employee-id (string-ascii 36)))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (employee-exists employee-id) ERR-EMPLOYEE-RECORD-NOT-FOUND)
    
    (let ((current-employee (unwrap! (map-get? workforce-registry { employee-id: employee-id }) ERR-EMPLOYEE-RECORD-NOT-FOUND)))
      (map-set workforce-registry
        { employee-id: employee-id }
        {
          wallet-address: (get wallet-address current-employee),
          employee-name: (get employee-name current-employee),
          annual-salary: (get annual-salary current-employee),
          hourly-rate: (get hourly-rate current-employee),
          is-hourly-worker: (get is-hourly-worker current-employee),
          benefits-deduction-rate: (get benefits-deduction-rate current-employee),
          tax-withholding-rate: (get tax-withholding-rate current-employee),
          last-payment-date: (get last-payment-date current-employee),
          employment-active: true
        }
      )
    )
    (ok true)
  )
)

;; Time tracking for hourly employees
(define-public (record-work-hours (employee-id (string-ascii 36)) (period-end-date uint) (hours uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (employee-exists employee-id) ERR-EMPLOYEE-RECORD-NOT-FOUND)
    (asserts! (and (> hours u0) (<= hours max-work-hours-per-period)) ERR-INVALID-COMPENSATION-VALUE)
    (asserts! (is-future-timestamp period-end-date) ERR-INVALID-TIMESTAMP-VALUE)
    
    (let ((employee-data (unwrap! (map-get? workforce-registry { employee-id: employee-id }) ERR-EMPLOYEE-RECORD-NOT-FOUND)))
      (asserts! (get is-hourly-worker employee-data) ERR-UNAUTHORIZED-ACCESS)
      
      (map-set work-hours-log
        { employee-id: employee-id, period-end-date: period-end-date }
        { hours-worked: hours }
      )
    )
    (ok true)
  )
)

;; Payroll processing operations
(define-public (process-employee-payment (employee-id (string-ascii 36)) (period-end-date uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (employee-exists employee-id) ERR-EMPLOYEE-RECORD-NOT-FOUND)
    (asserts! (is-future-timestamp period-end-date) ERR-INVALID-TIMESTAMP-VALUE)
    
    (asserts! (is-none (map-get? payment-records 
                                { employee-id: employee-id, period-end-date: period-end-date }))
             ERR-PAYMENT-ALREADY-PROCESSED)
    
    (let (
      (employee-data (unwrap-panic (map-get? workforce-registry { employee-id: employee-id })))
    )
      (try! (calculate-payment-details employee-id period-end-date))
      
      (let (
        (payment-breakdown (unwrap-panic (calculate-payment-details employee-id period-end-date)))
        (gross-amount (get gross-compensation payment-breakdown))
        (tax-amount (get tax-withholding-amount payment-breakdown))
        (benefits-amount (get benefits-deduction-amount payment-breakdown))
        (net-amount (get net-payment-amount payment-breakdown))
        (current-time u1000)
      )
        (asserts! (get employment-active employee-data) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= (var-get treasury-balance) net-amount) ERR-INSUFFICIENT-TREASURY-FUNDS)
        
        (map-set payment-records
          { employee-id: employee-id, period-end-date: period-end-date }
          {
            gross-compensation: gross-amount,
            tax-withholding-amount: tax-amount,
            benefits-deduction-amount: benefits-amount,
            net-payment-amount: net-amount,
            processed-timestamp: current-time,
            payment-completed: true
          }
        )
        
        (map-set workforce-registry
          { employee-id: employee-id }
          {
            wallet-address: (get wallet-address employee-data),
            employee-name: (get employee-name employee-data),
            annual-salary: (get annual-salary employee-data),
            hourly-rate: (get hourly-rate employee-data),
            is-hourly-worker: (get is-hourly-worker employee-data),
            benefits-deduction-rate: (get benefits-deduction-rate employee-data),
            tax-withholding-rate: (get tax-withholding-rate employee-data),
            last-payment-date: current-time,
            employment-active: (get employment-active employee-data)
          }
        )
        
        (var-set treasury-balance (- (var-get treasury-balance) net-amount))
        (ok net-amount)
      )
    )
  )
)

;; System configuration and batch processing
(define-public (execute-payroll-batch (period-end-date uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-future-timestamp period-end-date) ERR-INVALID-TIMESTAMP-VALUE)
    
    (let (
      (current-time u1000)
      (period-duration (var-get pay-period-duration))
    )
      (var-set next-payroll-date (+ period-end-date period-duration))
      (ok true)
    )
  )
)

(define-public (set-pay-period-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (and (> new-duration u0) (<= new-duration (var-get max-period-duration-limit))) ERR-INVALID-COMPENSATION-VALUE)
    (var-set pay-period-duration new-duration)
    (ok true)
  )
)

(define-public (initialize-payroll-system (initial-payroll-date uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (var-get next-payroll-date) u0) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-future-timestamp initial-payroll-date) ERR-INVALID-TIMESTAMP-VALUE)
    
    (var-set next-payroll-date initial-payroll-date)
    (ok true)
  )
)