# HarvestShare - Agricultural Cooperative Yield Distribution

## Overview

HarvestShare is a blockchain-based smart contract designed for agricultural cooperatives to transparently distribute harvest profits among stakeholders. Built on the Stacks blockchain, it automates seasonal profit-sharing for farmers, landowners, equipment providers, and investors.

## Problem Statement

Agricultural cooperatives face challenges in profit distribution:
- Manual calculation errors during harvest settlements
- Disputes over profit allocation percentages
- Delayed payments affecting farm operations
- Lack of transparency in cooperative finances
- Complex multi-stakeholder agreements

HarvestShare brings trust, automation, and transparency to farm profit distribution.

## Features

### 🎯 Core Capabilities
- **7 Stakeholder Slots**: Support for diverse cooperative members
- **Allocation-Based Distribution**: Use basis points for precise profit shares
- **Harvest Limits**: Set maximum payouts per stakeholder per season
- **Season Tracking**: Automated settlement cycles
- **Participation Management**: Enable/disable stakeholders flexibly
- **Lifetime Earnings**: Track cumulative payouts for accounting

### 🔒 Security Features
- Farm manager-only administration
- Input validation on all operations
- Immutable distribution history
- Transparent on-chain records

## Technical Specifications

- **Blockchain**: Stacks (Clarity Smart Contract)
- **Max Stakeholders**: 7
- **Contract Size**: ~149 lines
- **Error Codes**: 400-404

## Smart Contract Architecture

### Data Structures

```clarity
stakeholders map:
  - stake-id (uint)
  - farmer (principal)
  - allocation-bps (uint, basis points)
  - harvest-limit (uint)
  - lifetime-earnings (uint)
  - participating (bool)
```

### State Variables
- `stake-count`: Total registered stakeholders
- `harvest-silo`: Current unsettled harvest proceeds
- `cumulative-harvest`: All-time cooperative revenue
- `season-number`: Number of settlements completed

## Function Reference

### Administrative Functions

#### `onboard-stakeholder`
Register a new cooperative stakeholder with profit allocation.

**Parameters:**
- `farmer` (principal): Stakeholder wallet address
- `allocation-bps` (uint): Profit share in basis points (100 = 1%)
- `harvest-limit` (uint): Maximum payout per season in microSTX

**Returns:** `(ok stake-id)` on success

**Example:**
```clarity
;; Landowner gets 35% share, max 50 STX per season
(contract-call? .harvestshare onboard-stakeholder 
  'ST1LANDOWNER... 
  u3500 
  u50000000)

;; Primary farmer gets 30% share, max 45 STX
(contract-call? .harvestshare onboard-stakeholder 
  'ST1FARMER... 
  u3000 
  u45000000)

;; Equipment provider gets 15% share, max 20 STX
(contract-call? .harvestshare onboard-stakeholder 
  'ST1EQUIPMENT... 
  u1500 
  u20000000)
```

**Requirements:**
- Only farm manager can call
- Allocation-bps must be 1-10000
- Harvest-limit must be > 0
- Less than 7 stakeholders already registered

#### `adjust-participation`
Enable or disable a stakeholder's participation in distributions.

**Parameters:**
- `stake-id` (uint): ID of the stakeholder
- `participating` (bool): true to enable, false to disable

**Returns:** `(ok true)` on success

**Example:**
```clarity
;; Temporarily exclude stakeholder #4 from this season
(contract-call? .harvestshare adjust-participation u4 false)

;; Re-include for next season
(contract-call? .harvestshare adjust-participation u4 true)
```

### Harvest Functions

#### `deposit-harvest`
Add harvest proceeds to the silo for distribution.

**Parameters:**
- `amount` (uint): Amount in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** `(ok amount)` on success

**Example:**
```clarity
;; Deposit corn harvest proceeds: 150 STX
(contract-call? .harvestshare deposit-harvest u150000000)

;; Deposit wheat harvest proceeds: 75 STX
(contract-call? .harvestshare deposit-harvest u75000000)
```

**Requirements:**
- Amount must be > 0
- Caller must have sufficient STX balance
- Multiple deposits can accumulate before settlement

#### `settle-season`
Distribute all accumulated harvest proceeds to participating stakeholders.

**Parameters:** None

**Returns:** `(ok season-number)` on success

**Example:**
```clarity
;; End of growing season - distribute all profits
(contract-call? .harvestshare settle-season)
```

**Requirements:**
- Harvest silo must have balance > 0
- Distributes to all participating stakeholders
- Increments season number
- Resets silo to 0 after distribution

### Query Functions

#### `cooperative-stats`
Retrieve cooperative statistics.

**Returns:**
```clarity
{
  stakeholders: uint,
  cumulative-harvest: uint,
  harvest-silo: uint,
  season-number: uint
}
```

**Example:**
```clarity
(contract-call? .harvestshare cooperative-stats)
;; Returns: {stakeholders: u5, cumulative-harvest: u500000000, harvest-silo: u75000000, season-number: u8}
```

#### `lookup-stakeholder`
Get detailed information about a specific stakeholder.

**Parameters:**
- `stake-id` (uint): Stakeholder ID

**Returns:** Stakeholder details or none

**Example:**
```clarity
(contract-call? .harvestshare lookup-stakeholder u2)
```

#### `all-stakeholders`
Retrieve all registered stakeholders.

**Returns:** List of stakeholder records

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 400 | ERR-ACCESS-DENIED | Caller is not farm manager |
| 401 | ERR-INVALID-DATA | Invalid parameter value |
| 402 | ERR-STAKEHOLDER-LIMIT | Maximum stakeholders reached |
| 403 | ERR-EMPTY-SILO | No harvest proceeds to distribute |
| 404 | ERR-BAD-ALLOCATION | Allocation percentage out of range |

## Usage Examples

### Example 1: Family Farm Cooperative

```clarity
;; Setup 4-member family cooperative
;; Parents (landowners): 40% share
(contract-call? .harvestshare onboard-stakeholder 'ST1PARENTS... u4000 u60000000)

;; Adult child (primary farmer): 35% share
(contract-call? .harvestshare onboard-stakeholder 'ST1CHILD... u3500 u50000000)

;; Equipment lease company: 15% share
(contract-call? .harvestshare onboard-stakeholder 'ST1EQUIPMENT... u1500 u20000000)

;; Seed supplier (profit-share agreement): 10% share
(contract-call? .harvestshare onboard-stakeholder 'ST1SEEDS... u1000 u15000000)

;; After harvest: deposit proceeds
(contract-call? .harvestshare deposit-harvest u200000000) ;; Corn: 200 STX
(contract-call? .harvestshare deposit-harvest u150000000) ;; Soybeans: 150 STX

;; End of season: settle accounts
(contract-call? .harvestshare settle-season)
```

### Example 2: Community Supported Agriculture (CSA)

```clarity
;; Primary farmer: 50%
(contract-call? .harvestshare onboard-stakeholder 'ST1FARMER... u5000 u100000000)

;; CSA member investors (3 members @ ~15% each)
(contract-call? .harvestshare onboard-stakeholder 'ST1INVESTOR1... u1500 u30000000)
(contract-call? .harvestshare onboard-stakeholder 'ST1INVESTOR2... u1500 u30000000)
(contract-call? .harvestshare onboard-stakeholder 'ST1INVESTOR3... u1500 u30000000)

;; Weekly harvest deposits throughout growing season
(contract-call? .harvestshare deposit-harvest u5000000)  ;; Week 1
(contract-call? .harvestshare deposit-harvest u8000000)  ;; Week 2
;; ... continue weekly deposits ...

;; Quarterly settlement
(contract-call? .harvestshare settle-season)
```

### Example 3: Multi-Crop Cooperative

```clarity
;; Configure diverse stakeholders
(contract-call? .harvestshare onboard-stakeholder 'ST1LANDOWNER... u3000 u50000000)
(contract-call? .harvestshare onboard-stakeholder 'ST1FARMER1... u2500 u40000000)
(contract-call? .harvestshare onboard-stakeholder 'ST1FARMER2... u2500 u40000000)
(contract-call? .harvestshare onboard-stakeholder 'ST1IRRIGATION... u1000 u15000000)
(contract-call? .harvestshare onboard-stakeholder 'ST1STORAGE... u1000 u15000000)

;; Deposit by crop type
(contract-call? .harvestshare deposit-harvest u100000000) ;; Wheat
(contract-call? .harvestshare deposit-harvest u80000000)  ;; Barley
(contract-call? .harvestshare deposit-harvest u60000000)  ;; Oats

;; Season-end distribution
(contract-call? .harvestshare settle-season)
```

### Example 4: Managing Seasonal Workers

```clarity
;; Add seasonal worker for harvest period
(contract-call? .harvestshare onboard-stakeholder 'ST1SEASONAL... u500 u5000000)

;; After season, exclude from winter distributions
(contract-call? .harvestshare adjust-participation u7 false)

;; Re-include next growing season
(contract-call? .harvestshare adjust-participation u7 true)
```

## Distribution Logic

### Payout Calculation Process

1. **Silo Total**: Current harvest silo balance
2. **Allocation Calculation**: `(silo × allocation-bps) / 10000`
3. **Limit Enforcement**: `min(calculated-amount, harvest-limit)`
4. **Transfer**: Send computed amount to farmer
5. **Tracking**: Update lifetime-earnings

### Example Calculation

**Setup:**
- Harvest Silo: 200 STX (200,000,000 microSTX)
- Landowner: 4000 bps (40%), limit 100 STX
- Farmer: 3500 bps (35%), limit 80 STX
- Equipment: 1500 bps (15%), limit 40 STX
- Supplier: 1000 bps (10%), limit 30 STX

**Calculation:**
- Landowner: (200M × 4000) / 10000 = 80M (80 STX) ✓ Under limit
- Farmer: (200M × 3500) / 10000 = 70M (70 STX) ✓ Under limit
- Equipment: (200M × 1500) / 10000 = 30M (30 STX) ✓ Under limit
- Supplier: (200M × 1000) / 10000 = 20M (20 STX) ✓ Under limit
- Total Distributed: 80 + 70 + 30 + 20 = 200 STX

## Deployment Guide

### Prerequisites
- Stacks wallet with STX
- Understanding of cooperative structures
- Clarinet CLI or Hiro Platform access

### Deployment Steps

1. **Initialize Project**
```bash
clarinet new farm-cooperative
cd farm-cooperative
```

2. **Add Contract**
```bash
# Copy harvestshare.clar to contracts/
clarinet check
```

3. **Configure Cooperative**
Document stakeholder agreements off-chain

4. **Test Distribution Logic**
```bash
clarinet test
```

5. **Deploy to Network**
```bash
clarinet deploy --testnet  # Test thoroughly
clarinet deploy --mainnet  # Production
```