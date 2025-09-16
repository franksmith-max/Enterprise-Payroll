# Enterprise Blockchain Payroll System

A fully automated, blockchain-based human resources and payroll management platform designed for enterprise-scale operations. This smart contract provides comprehensive employee lifecycle management with immutable audit trails and complete regulatory compliance.

## Features

### Core Functionality
- **Employee Lifecycle Management**: Complete registration, update, activation/deactivation workflows
- **Automated Compensation Calculations**: Support for both hourly and salaried employees
- **Tax and Benefits Processing**: Configurable withholding rates and deduction calculations
- **Immutable Audit Trails**: Blockchain-based payment history and transaction records
- **Time Tracking Integration**: Built-in work hours logging for hourly employees
- **Treasury Management**: Secure fund management with withdrawal controls
- **Batch Processing**: Efficient payroll runs for multiple employees
- **Regulatory Compliance**: Built-in validation and error handling

### Employee Types Supported
- **Hourly Workers**: Time-based compensation with configurable hourly rates
- **Salaried Employees**: Fixed annual compensation with period-based payments
- **Mixed Workforce**: Support for both employee types in single system

## Technical Specifications

### Constants and Limits
- Maximum tax withholding rate: 100% (10,000 basis points)
- Maximum benefits deduction rate: 100% (10,000 basis points)
- Maximum annual salary cap: $1 trillion
- Maximum hourly wage cap: $1 million
- Maximum work hours per period: 1,000 hours
- Standard pay period: 14 days (biweekly)
- Maximum pay period length: 30 days

### Data Structures

#### Employee Registry
```clarity
workforce-registry: {
  employee-id: string-ascii 36,
  wallet-address: principal,
  employee-name: string-ascii 50,
  annual-salary: uint,
  hourly-rate: uint,
  is-hourly-worker: bool,
  benefits-deduction-rate: uint,
  tax-withholding-rate: uint,
  last-payment-date: uint,
  employment-active: bool
}
```

#### Payment Records
```clarity
payment-records: {
  employee-id: string-ascii 36,
  period-end-date: uint,
  gross-compensation: uint,
  tax-withholding-amount: uint,
  benefits-deduction-amount: uint,
  net-payment-amount: uint,
  processed-timestamp: uint,
  payment-completed: bool
}
```

#### Work Hours Log
```clarity
work-hours-log: {
  employee-id: string-ascii 36,
  period-end-date: uint,
  hours-worked: uint
}
```

## API Reference

### Administrative Functions

#### `register-employee`
Register a new employee in the system.
```clarity
(register-employee 
  employee-id 
  wallet-address 
  employee-name 
  annual-salary 
  hourly-rate 
  is-hourly 
  benefits-rate 
  tax-rate)
```

#### `update-employee-info`
Update existing employee information.
```clarity
(update-employee-info 
  employee-id 
  wallet-address 
  employee-name 
  annual-salary 
  hourly-rate 
  is-hourly 
  benefits-rate 
  tax-rate)
```

#### `deactivate-employee`
Deactivate an employee (suspend payroll).
```clarity
(deactivate-employee employee-id)
```

#### `reactivate-employee`
Reactivate a previously deactivated employee.
```clarity
(reactivate-employee employee-id)
```

### Payroll Processing

#### `process-employee-payment`
Process payment for a specific employee and pay period.
```clarity
(process-employee-payment employee-id period-end-date)
```

#### `execute-payroll-batch`
Execute batch payroll processing for a pay period.
```clarity
(execute-payroll-batch period-end-date)
```

### Time Tracking

#### `record-work-hours`
Record work hours for hourly employees.
```clarity
(record-work-hours employee-id period-end-date hours)
```

### Treasury Management

#### `add-treasury-funds`
Add funds to the payroll treasury.
```clarity
(add-treasury-funds deposit-amount)
```

#### `withdraw-treasury-funds`
Withdraw funds from the treasury (admin only).
```clarity
(withdraw-treasury-funds withdrawal-amount)
```

### System Configuration

#### `set-pay-period-duration`
Configure the pay period length in seconds.
```clarity
(set-pay-period-duration new-duration)
```

#### `initialize-payroll-system`
Initialize the payroll system with first payroll date.
```clarity
(initialize-payroll-system initial-payroll-date)
```

### Read-Only Functions

#### `get-employee-profile`
Retrieve complete employee information.
```clarity
(get-employee-profile employee-id)
```

#### `get-payment-history`
Get payment details for specific employee and period.
```clarity
(get-payment-history employee-id period-end-date)
```

#### `calculate-payment-details`
Calculate payment breakdown without processing.
```clarity
(calculate-payment-details employee-id period-end-date)
```

#### `get-treasury-balance`
Get current treasury balance.
```clarity
(get-treasury-balance)
```

#### `get-employee-count`
Get total number of registered employees.
```clarity
(get-employee-count)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks administrative privileges |
| u101 | ERR-EMPLOYEE-RECORD-NOT-FOUND | Employee ID not found in system |
| u102 | ERR-INSUFFICIENT-TREASURY-FUNDS | Treasury balance insufficient for payment |
| u103 | ERR-EMPLOYEE-ALREADY-EXISTS | Employee ID already registered |
| u104 | ERR-INVALID-COMPENSATION-VALUE | Invalid salary, hourly rate, or amount |
| u105 | ERR-INVALID-TIMESTAMP-VALUE | Invalid or past timestamp |
| u106 | ERR-PAYMENT-ALREADY-PROCESSED | Payment already processed for period |
| u107 | ERR-INVALID-INPUT-PARAMETERS | Invalid function parameters |
| u108 | ERR-INVALID-PERCENTAGE-VALUE | Invalid percentage rate (exceeds 100%) |
| u109 | ERR-INVALID-EMPLOYEE-NAME | Invalid or empty employee name |
| u110 | ERR-INVALID-WALLET-ADDRESS | Invalid wallet address format |

## Usage Examples

### Register Salaried Employee
```clarity
(register-employee 
  "emp-001-2024-john-doe-senior-dev" 
  'SP1ABCD...WXYZ 
  "John Doe" 
  u100000 ;; $100,000 annual salary
  u0 ;; No hourly rate for salaried
  false ;; Not hourly worker
  u500 ;; 5% benefits deduction
  u2500) ;; 25% tax withholding
```

### Register Hourly Employee
```clarity
(register-employee 
  "emp-002-2024-jane-smith-contractor" 
  'SP2EFGH...STUV 
  "Jane Smith" 
  u0 ;; No annual salary for hourly
  u50 ;; $50 per hour
  true ;; Hourly worker
  u300 ;; 3% benefits deduction
  u2000) ;; 20% tax withholding
```

### Record Hours and Process Payment
```clarity
;; Record 80 hours for pay period
(record-work-hours "emp-002-2024-jane-smith-contractor" u1640995200 u80)

;; Process payment for the period
(process-employee-payment "emp-002-2024-jane-smith-contractor" u1640995200)
```

## Security Considerations

### Access Control
- Only the contract administrator can perform write operations
- Employee wallet addresses are validated to prevent zero addresses
- All percentage rates are bounded to prevent overflow attacks

### Input Validation
- Comprehensive validation for all user inputs
- Bounds checking on all numerical values
- String length validation for names and IDs
- Timestamp validation to prevent past-date processing

### Financial Security
- Treasury balance checks before payment processing
- Atomic operations to prevent partial payment states
- Immutable payment records for audit compliance
- Prevention of double-payment processing

## Deployment Requirements

### Prerequisites
- Stacks blockchain environment
- Administrative wallet with sufficient STX for deployment
- Initial treasury funding for payroll operations

### Deployment Steps
1. Deploy the smart contract to Stacks blockchain
2. Initialize the payroll system with first payroll date
3. Add initial treasury funds
4. Register employees
5. Configure pay periods and rates

## Compliance Features

### Audit Trail
- Immutable payment history on blockchain
- Complete transaction breakdown for each payment
- Timestamp tracking for all operations
- Employee status change history

### Tax Compliance
- Configurable tax withholding rates
- Detailed tax amount calculations
- Period-based tax reporting data
- Support for various tax jurisdictions

### Benefits Management
- Flexible benefits deduction rates
- Automated benefits calculations
- Integration-ready for benefits providers
- Employee-specific benefit configurations

## Support and Maintenance

### Monitoring
- Treasury balance monitoring
- Employee status tracking
- Payment processing verification
- Error code analysis for troubleshooting

### Upgrades
- Read-only functions for system inspection
- Configuration updates through admin functions
- Employee data migration capabilities
- Backward-compatible data structures