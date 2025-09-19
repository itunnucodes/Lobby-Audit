# Lobbying Transparency Smart Contract

## Overview

The Lobbying Transparency Smart Contract is a blockchain-based solution designed to provide transparent tracking of lobbying activities, expenditures, and ensure public accountability in government interactions. Built on the Stacks blockchain, this contract creates an immutable record of all lobbying activities and financial expenditures.

## Features

### Core Functionality
- **Lobbyist Registration**: Secure registration system with fee-based entry
- **Activity Tracking**: Comprehensive logging of lobbying meetings and interactions
- **Expenditure Reporting**: Detailed financial reporting with categorization
- **Quarterly Reports**: Structured periodic reporting requirements
- **Verification System**: Multi-tier verification by authorized personnel
- **Compliance Monitoring**: Automated compliance checking and status tracking

### Transparency Features
- **Public Records**: All activities and expenditures are publicly viewable
- **Real-time Tracking**: Immediate visibility into lobbying activities
- **Historical Data**: Complete audit trail of all interactions
- **Verification Status**: Clear indication of verified vs unverified entries

## Smart Contract Architecture

### Data Structures

#### Lobbyists
- Unique ID and principal address
- Name, organization, and contact information
- Registration date and current status
- Total expenditures and last report timestamp

#### Lobbying Activities
- Target official and issue description
- Meeting details (date, duration, type)
- Verification status and reporting timestamp

#### Expenditure Reports
- Amount, purpose, and recipient
- Expenditure date and category
- Associated lobbyist and reporting details

#### Quarterly Reports
- Aggregated expenditure and activity data
- Verification status and submission timestamp

### Access Control
- **Contract Owner**: Administrative functions and contract management
- **Authorized Verifiers**: Activity and report verification
- **Registered Lobbyists**: Activity and expenditure reporting
- **Public**: Read-only access to all transparent data

## Installation and Deployment

### Prerequisites
- Stacks CLI installed
- Access to Stacks testnet or mainnet
- STX tokens for deployment and registration fees

### Deployment Steps
1. Clone the repository
2. Compile the contract using Clarity CLI
3. Deploy to desired Stacks network
4. Configure initial parameters (fees, thresholds)
5. Authorize initial verifiers

```bash
# Example deployment command
clarinet deploy --network testnet
```

## Usage Guide

### For Lobbyists

#### Registration
```clarity
(contract-call? .lobbying-transparency register-lobbyist 
    "John Smith" 
    "Advocacy Group Inc" 
    "contact@example.com")
```

#### Reporting Activities
```clarity
(contract-call? .lobbying-transparency report-activity
    "Senator Johnson"
    "Discussion about healthcare policy reform"
    u2024050115  ;; block height
    u60          ;; 60 minutes
    "meeting")
```

#### Reporting Expenditures
```clarity
(contract-call? .lobbying-transparency report-expenditure
    u1000000     ;; 1 STX in microSTX
    "Business lunch discussion"
    "Senator Johnson"
    u2024050115  ;; block height
    "meals")
```

### For Administrators

#### Setting Registration Fee
```clarity
(contract-call? .lobbying-transparency set-registration-fee u2000000) ;; 2 STX
```

#### Authorizing Verifiers
```clarity
(contract-call? .lobbying-transparency authorize-verifier 'ST1EXAMPLE...)
```

### For Verifiers

#### Verifying Activities
```clarity
(contract-call? .lobbying-transparency verify-activity u1)
```

#### Verifying Quarterly Reports
```clarity
(contract-call? .lobbying-transparency verify-quarterly-report u1 u2 u2024)
```

## Configuration Parameters

### Default Settings
- **Registration Fee**: 1 STX (1,000,000 microSTX)
- **Minimum Expenditure Threshold**: 0.5 STX (500,000 microSTX)
- **Reporting Period**: 2,160 blocks (~15 days)
- **Contract Status**: Active

### Configurable Parameters
- Registration fees for new lobbyists
- Minimum reportable expenditure amounts
- Reporting period requirements
- Contract activation status

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-found | Requested entity not found |
| u102 | err-invalid-input | Invalid input parameters |
| u103 | err-already-exists | Entity already exists |
| u104 | err-unauthorized | Insufficient permissions |
| u105 | err-invalid-amount | Invalid expenditure amount |
| u106 | err-invalid-period | Invalid time period |
| u107 | err-report-not-submitted | Required report missing |
| u108 | err-already-registered | Lobbyist already registered |
| u109 | err-invalid-fee | Invalid fee amount |
| u110 | err-invalid-threshold | Invalid threshold setting |
| u111 | err-invalid-id | Invalid entity ID |
| u112 | err-invalid-quarter | Invalid quarter (1-4) |
| u113 | err-invalid-year | Invalid year (2020-2100) |

## Read-Only Functions

### Public Data Access
- `get-lobbyist(lobbyist-id)`: Retrieve lobbyist information
- `get-activity(activity-id)`: Get activity details
- `get-expenditure(expenditure-id)`: View expenditure report
- `get-quarterly-report(lobbyist-id, quarter, year)`: Access quarterly data
- `check-compliance(lobbyist-id)`: Monitor compliance status

### System Information
- `get-contract-info()`: Current contract parameters
- `is-verifier-authorized(principal)`: Check verifier status

## Security Features

### Input Validation
- String length limits for all text fields
- Amount validation for expenditures and fees
- Date validation for activities and reports
- Principal address validation

### Access Control
- Role-based permissions system
- Owner-only administrative functions
- Verifier authorization requirements
- Registered lobbyist restrictions

### Data Integrity
- Immutable record creation
- Verification tracking
- Compliance monitoring
- Emergency withdrawal protection

## Compliance and Reporting

### Regular Reporting Requirements
- Lobbyists must report activities within the reporting period
- Expenditures above threshold must be documented
- Quarterly reports required for comprehensive tracking

### Verification Process
- Activities require verification by authorized personnel
- Quarterly reports must be verified for compliance
- Non-compliance can result in suspension

### Public Accountability
- All verified data is publicly accessible
- Historical records provide complete audit trail
- Real-time compliance status monitoring

## API Reference

### Public Functions
- `register-lobbyist()`: Register new lobbyist
- `update-lobbyist-info()`: Update registration details
- `report-activity()`: Log lobbying activity
- `report-expenditure()`: Record expenditure
- `submit-quarterly-report()`: Submit periodic report

### Administrative Functions
- `set-registration-fee()`: Adjust registration costs
- `set-min-expenditure-threshold()`: Set reporting minimums
- `authorize-verifier()`: Grant verification permissions
- `suspend-lobbyist()`: Suspend non-compliant lobbyists

### Verification Functions
- `verify-activity()`: Confirm activity authenticity
- `verify-quarterly-report()`: Validate quarterly submissions