# Stellaris - Decentralized Space Colony Management Protocol

A sophisticated smart contract system for managing succession protocols and resource allocation in space colony operations on the Stacks blockchain.

## 🚀 Overview

Stellaris is a blockchain-based protocol designed to manage space colonies through decentralized governance, automated succession protocols, and transparent resource allocation. The system ensures continuity of operations even when Earth contact is lost, making it ideal for deep space exploration missions.

## 📋 Table of Contents

- [Features](#-features)
- [Architecture](#-architecture)
- [Installation](#-installation)
- [Usage](#-usage)
- [API Reference](#-api-reference)
- [Error Codes](#-error-codes)
- [Constants](#-constants)
- [Security Considerations](#-security-considerations)
- [Contributing](#-contributing)
- [License](#-license)

## ✨ Features

### Core Functionality
- **Colony Management**: Establish and manage space colonies with designated mission commanders
- **Succession Protocol**: Automated succession when Earth contact is lost beyond specified thresholds
- **Resource Allocation**: Transparent distribution of space resources to beneficiaries
- **Mission Logging**: Comprehensive logging of mission activities and resource assignments
- **Earth Contact Monitoring**: Track communication cycles with Earth-based control

### Advanced Features
- **Input Validation**: Comprehensive validation and sanitization of all inputs
- **Resource Type Validation**: Support for multiple resource types (minerals, tech modules, energy crystals, etc.)
- **Time-based Triggers**: Automatic protocol activation based on communication timeouts
- **Allocation Management**: Prevent over-allocation of resources beyond 100% capacity

## 🏗 Architecture

### Data Structures

#### Colony Registry (`stellaris-colonies`)
Stores core colony information:
```clarity
{
    operational: bool,           // Colony operational status
    mission-commander: principal, // Designated successor
    last-protocol-scan: uint,    // Last system update
    protocol-activated: bool,    // Succession protocol status
    total-allocations: uint      // Total resource allocations
}
```

#### Beneficiary Registry (`stellaris-beneficiaries`)
Manages resource allocations:
```clarity
{
    resource-allocation: uint,        // Percentage allocation (1-100)
    resource-type: string-ascii 14,   // Type of resource
    mission-log: optional string-utf8 256  // Mission notes
}
```

#### Leader Metrics (`stellaris-leader-metrics`)
Tracks communication and operational metrics:
```clarity
{
    last-earth-contact: uint,  // Last successful Earth communication
    orbit-cycle: uint          // Expected communication interval
}
```

## 🔧 Installation

### Prerequisites
- Stacks blockchain development environment
- Clarity smart contract deployment tools
- Access to a Stacks testnet or mainnet node

### Deployment
1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd stellaris-protocol
   ```

2. Deploy the contract:
   ```bash
   clarinet deploy --testnet
   ```

3. Verify deployment:
   ```bash
   clarinet console
   ```

## 📘 Usage

### 1. Establishing a Colony

```clarity
;; Establish a new space colony with a designated mission commander
(contract-call? .stellaris establish-colony 'SP2COMMANDER...)
```

### 2. Assigning Beneficiaries

```clarity
;; Assign resource allocation to a beneficiary
(contract-call? .stellaris assign-beneficiary 
    'SP2BENEFICIARY...
    u25  ;; 25% allocation
    "RARE-MINERALS"
    (some u"Priority allocation for mining operations"))
```

### 3. Submitting Earth Reports

```clarity
;; Report successful Earth contact with custom orbit cycle
(contract-call? .stellaris submit-earth-report (some u7776000)) ;; 90 days
```

### 4. Executing Succession Protocol

```clarity
;; Mission commander can activate succession when Earth contact is lost
(contract-call? .stellaris execute-succession-protocol 'SP2COLONYLEADER...)
```

## 📚 API Reference

### Public Functions

#### `establish-colony`
**Purpose**: Create a new colony entry in the Stellaris registry  
**Parameters**: 
- `mission-commander` (principal): Designated successor for the colony  
**Returns**: `(response bool uint)`  
**Restrictions**: Colony leader cannot be the same as mission commander

#### `assign-beneficiary`
**Purpose**: Allocate resources to specific beneficiaries  
**Parameters**: 
- `beneficiary` (principal): Resource recipient
- `allocation` (uint): Percentage allocation (1-100)
- `resource` (string-ascii 14): Resource type
- `log` (optional string-utf8 256): Mission notes  
**Returns**: `(response bool uint)`

#### `submit-earth-report`
**Purpose**: Record successful Earth communication  
**Parameters**: 
- `optional-cycle` (optional uint): Custom orbit cycle duration  
**Returns**: `(response bool uint)`

#### `execute-succession-protocol`
**Purpose**: Activate succession protocol when conditions are met  
**Parameters**: 
- `colony-leader` (principal): Target colony for succession  
**Returns**: `(response bool uint)`  
**Restrictions**: Only mission commander can execute

#### `deactivate-colony`
**Purpose**: Safely shut down colony operations  
**Returns**: `(response bool uint)`

#### `update-mission-commander`
**Purpose**: Change the designated mission commander  
**Parameters**: 
- `new-commander` (principal): New succession leader  
**Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-colony`
**Purpose**: Retrieve colony information  
**Parameters**: `leader` (principal)  
**Returns**: `(optional colony-data)`

#### `get-beneficiary`
**Purpose**: Get beneficiary allocation details  
**Parameters**: `colony-leader` (principal), `beneficiary` (principal)  
**Returns**: `(optional beneficiary-data)`

#### `is-colony-operational`
**Purpose**: Check if colony is active and operational  
**Parameters**: `leader` (principal)  
**Returns**: `bool`

#### `get-leader-metrics`
**Purpose**: Retrieve leader communication metrics  
**Parameters**: `leader` (principal)  
**Returns**: `(optional metrics-data)`

#### `get-valid-resource-types`
**Purpose**: List all supported resource types  
**Returns**: `(list 6 (string-ascii 14))`

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-ACCESS-DENIED` | Insufficient permissions for operation |
| 101 | `ERR-COLONY-ALREADY-ESTABLISHED` | Colony already exists for this leader |
| 102 | `ERR-COLONY-NOT-FOUND` | Colony does not exist |
| 103 | `ERR-INVALID-COLONIST` | Invalid colonist/beneficiary |
| 104 | `ERR-PROTOCOL-ACTIVATED` | Succession protocol already active |
| 105 | `ERR-INSUFFICIENT-RESOURCES` | Not enough resources for operation |
| 106 | `ERR-INVALID-ORBIT-DURATION` | Orbit cycle outside valid range |
| 107 | `ERR-ZERO-ALLOCATION` | Resource allocation cannot be zero |
| 108 | `ERR-INVALID-COMMANDER` | Invalid mission commander |
| 109 | `ERR-INVALID-RESOURCE-TYPE` | Unsupported resource type |
| 110 | `ERR-INVALID-MISSION-LOG` | Mission log validation failed |
| 111 | `ERR-INVALID-ALLOCATION-RATIO` | Total allocations exceed 100% |

## 📊 Constants

### Resource Types
- `RARE-MINERALS`: Scarce mineral resources
- `TECH-MODULES`: Technology components
- `ENERGY-CRYSTALS`: Power generation materials
- `BIO-SAMPLES`: Biological specimens
- `QUANTUM-CORES`: Quantum computing elements
- `STELLAR-DATA`: Astronomical information

### Operational Limits
- **Maximum Allocation**: 100% (u100)
- **Minimum Allocation**: 1% (u1)
- **Maximum Orbit Duration**: 365 days (u31536000 seconds)
- **Minimum Orbit Duration**: 30 days (u2592000 seconds)

## 🔒 Security Considerations

### Access Control
- Colony leaders have exclusive control over their colonies
- Mission commanders can only execute succession protocols
- Beneficiaries cannot modify their own allocations

### Validation & Sanitization
- All inputs are validated and sanitized before processing
- Resource type validation prevents invalid resource assignments
- Allocation ratios are bounded to prevent over-allocation
- Mission logs are length-validated and sanitized

### Protocol Safety
- Succession protocols can only be activated once
- Time-based validation prevents premature protocol execution
- Total allocations cannot exceed 100% capacity

### Recommendations
1. **Regular Earth Contact**: Maintain communication within orbit cycles
2. **Trusted Commanders**: Carefully select mission commanders
3. **Resource Planning**: Plan allocations carefully as they affect succession
4. **Monitoring**: Regularly check colony operational status
