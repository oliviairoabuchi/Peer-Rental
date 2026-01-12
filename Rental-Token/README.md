# Equipment Lease Marketplace

A decentralized peer-to-peer equipment leasing platform built on the Stacks blockchain. This smart contract enables trustless equipment sharing with automated payments, NFT-based lease certificates, comprehensive maintenance tracking, and transparent governance.

## Overview

The Equipment Lease Marketplace eliminates intermediaries in equipment rental transactions by leveraging blockchain technology to ensure trust through smart contract automation and immutable record-keeping. Equipment owners can list their assets, renters can lease them through formal agreements, and all transactions are transparently recorded on-chain.

## Key Features

### Equipment Registry
- Register equipment with detailed metadata including name, description, estimated value, category, and condition
- Track equipment availability status
- Automated maintenance scheduling and tracking
- Support for multiple equipment categories: construction, medical, industrial, technology, and automotive

### Lease Management
- Create formal lease agreements with customizable terms
- Automated payment scheduling with configurable monthly rates
- Security deposit support
- NFT certificates representing transferable lease rights
- Lease termination and equipment release functionality

### Payment Processing
- Automated payment distribution between equipment owners and platform
- Configurable platform fees (up to 10% maximum)
- Support for multiple payment types: monthly rent, deposits, penalties, and maintenance
- Complete payment history and audit trail

### Maintenance Tracking
- Log maintenance services with cost and detailed notes
- Automated maintenance scheduling (quarterly by default)
- Maintenance due notifications
- Complete service history per equipment

### Governance
- Contract ownership management
- Platform fee configuration
- Emergency pause functionality
- Contract balance recovery mechanisms

## Smart Contract Architecture

### Data Structures

**Equipment Registry**
```
- equipment-id: Unique identifier
- name: Equipment name (up to 256 characters)
- description: Detailed description (up to 512 characters)
- owner: Equipment owner's principal
- value-estimate: Estimated equipment value in microSTX
- category: Equipment category classification
- condition: Current condition rating
- is-available: Availability status
- maintenance-due-at-block: Next scheduled maintenance block
- registered-at-block: Registration timestamp
```

**Lease Agreements**
```
- lease-id: Unique identifier
- equipment-id: Associated equipment
- lessor: Equipment owner's principal
- lessee: Renter's principal
- start-block: Lease start block height
- end-block: Lease expiration block height
- monthly-rate: Monthly payment amount in microSTX
- deposit-amount: Security deposit in microSTX
- is-active: Active status
- total-paid: Cumulative payments received
- payment-due-at-block: Next payment due block
- created-at-block: Creation timestamp
```

## Public Functions

### Equipment Management

**register-equipment**
```
(register-equipment 
  (equipment-name (string-ascii 256))
  (equipment-description (string-ascii 512))
  (estimated-value uint)
  (equipment-category (string-ascii 64))
  (equipment-condition (string-ascii 32)))
```
Registers new equipment in the marketplace. Returns the unique equipment ID.

**set-equipment-availability**
```
(set-equipment-availability (equipment-id uint) (available bool))
```
Updates equipment availability status. Only callable by equipment owner.

### Lease Operations

**create-lease**
```
(create-lease 
  (equipment-id uint)
  (renter principal)
  (duration-blocks uint)
  (monthly-payment uint)
  (security-deposit uint))
```
Creates a new lease agreement and issues an NFT certificate to the renter. Returns the lease ID.

**make-payment**
```
(make-payment (lease-id uint) (payment-category (string-ascii 32)))
```
Processes lease payments with automatic fee distribution. Supports payment types: "monthly", "deposit", "penalty", "maintenance".

**end-lease**
```
(end-lease (lease-id uint))
```
Terminates an active lease, burns the NFT certificate, and makes equipment available again.

**transfer-lease**
```
(transfer-lease (lease-id uint) (new-lessee principal))
```
Transfers lease certificate ownership to a new lessee.

### Maintenance

**log-maintenance**
```
(log-maintenance 
  (equipment-id uint)
  (service-description (string-ascii 64))
  (service-cost uint)
  (service-notes (string-ascii 256)))
```
Records maintenance service and updates the next maintenance schedule.

### Administrative Functions

**transfer-ownership**
```
(transfer-ownership (new-owner principal))
```
Transfers contract ownership. Only callable by current owner.

**set-platform-fee**
```
(set-platform-fee (new-fee uint))
```
Updates platform fee in basis points (max 1000 = 10%). Only callable by owner.

**toggle-marketplace-status**
```
(toggle-marketplace-status)
```
Pauses or resumes marketplace operations. Only callable by owner.

**emergency-withdraw**
```
(emergency-withdraw (amount uint))
```
Emergency function to withdraw contract balance. Only callable by owner when marketplace is paused.

## Read-Only Functions

- `get-equipment-info`: Retrieve equipment details
- `get-lease-info`: Retrieve lease agreement details
- `get-payment-info`: Retrieve payment transaction details
- `get-maintenance-info`: Retrieve maintenance record details
- `is-payment-overdue`: Check if lease payment is overdue
- `is-maintenance-due`: Check if equipment maintenance is due
- `get-certificate-owner`: Get current lease certificate holder
- `get-equipment-total`: Get total registered equipment count
- `get-lease-total`: Get total lease count

## Constants and Configuration

### Equipment Categories
- construction
- medical
- industrial
- technology
- automotive

### Condition Ratings
- new
- excellent
- good
- fair

### Payment Types
- monthly
- deposit
- penalty
- maintenance

### Timing Constants
- Blocks per month: 4,320 blocks
- Blocks per quarter: 8,640 blocks (maintenance interval)

### Platform Configuration
- Maximum platform fee: 10% (1000 basis points)
- Default platform fee: 2.5% (250 basis points)
- Basis points divisor: 10,000

## Error Codes

- 100: Unauthorized access
- 101: Not found
- 102: Already exists
- 103: Invalid amount
- 104: Insufficient funds
- 105: Lease expired
- 106: Lease inactive
- 107: Invalid duration
- 108: Equipment unavailable
- 109: Payment failed
- 110: Invalid principal
- 111: Maintenance required
- 112: Invalid input

## Usage Examples

### Registering Equipment
```clarity
(contract-call? .equipment-lease register-equipment 
  "Hydraulic Excavator CAT 320"
  "2020 Caterpillar 320 excavator with 2500 operating hours, GPS system, and quick coupler"
  u50000000000
  "construction"
  "excellent")
```

### Creating a Lease
```clarity
(contract-call? .equipment-lease create-lease 
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u43200  ;; 10 months
  u5000000
  u10000000)
```

### Making a Payment
```clarity
(contract-call? .equipment-lease make-payment u1 "monthly")
```

## Security Considerations

- All financial transactions are validated and use built-in STX transfer functions
- Equipment ownership is verified before allowing modifications
- Lease operations require proper authorization from lessor or lessee
- Principal validation prevents invalid addresses
- Platform fee has a maximum cap to prevent excessive charges
- Emergency functions require marketplace pause to prevent abuse
- NFT certificates provide proof of lease ownership