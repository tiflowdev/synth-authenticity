# SynthAuthenticity Smart Contract

## Overview

SynthAuthenticity is a revolutionary blockchain-based supply chain authentication platform built on the Stacks blockchain using Clarity. The platform creates tamper-proof product genealogies while preserving sensitive business information through a decentralized verification ecosystem.

## Features

### Core Capabilities

- **Product Registration**: Manufacturers can register products with unique cryptographic hashes
- **Supply Chain Tracking**: Complete genealogy tracking from manufacture to end consumer
- **Proof-of-Authenticity**: Validator-based consensus mechanism for product verification
- **Authenticity Tokens**: Tradeable, time-bound tokens representing product authenticity
- **Counterfeit Detection**: Multi-validator system for identifying fraudulent products
- **Manufacturer Reputation**: Built-in reputation scoring system for manufacturers
- **Validator Staking**: Economic incentives for accurate product verification

### Product Status Types

1. **Authentic** (status: 1) - Verified as genuine by validators
2. **Pending** (status: 2) - Awaiting verification
3. **Flagged** (status: 3) - Suspicious, requires additional verification
4. **Counterfeit** (status: 4) - Confirmed as fraudulent

## Contract Architecture

### Data Structures

#### Products Map
Stores core product information including:
- Manufacturer principal
- Product hash (32-byte cryptographic fingerprint)
- Registration timestamp
- Current status
- Product category
- Verification count
- Authenticity score

#### Product Genealogy Map
Tracks complete supply chain history:
- Handler at each stage
- Location information
- Timestamp of each action
- Action description
- Verification status

#### Manufacturers Map
Maintains manufacturer registry:
- Registration status
- Reputation score (0-100+)
- Total products registered
- Verification accuracy

#### Validators Map
Manages validator network:
- Active status
- Stake amount
- Successful validations
- Failed validations
- Reputation score

#### Authenticity Tokens Map
Tradeable verification tokens:
- Associated product ID
- Current owner
- Issue timestamp
- Expiration timestamp
- Transferability flag

#### Verifications Map
Complete verification history:
- Product ID
- Validator principal
- Verification timestamp
- Result (authentic/counterfeit)
- Confidence score

## Public Functions

### Manufacturer Functions

#### `register-manufacturer`
Registers a new manufacturer on the platform.

```clarity
(register-manufacturer)
```

**Returns**: `(ok true)` on success

**Example**:
```clarity
(contract-call? .synth-authenticity register-manufacturer)
```

#### `register-product`
Registers a new product with cryptographic hash and category.

```clarity
(register-product (product-hash (buff 32)) (category (string-ascii 50)))
```

**Parameters**:
- `product-hash`: 32-byte unique identifier for the product
- `category`: Product category (e.g., "luxury-goods", "pharmaceuticals")

**Returns**: `(ok product-id)` with the new product ID

**Requirements**:
- Caller must be a registered manufacturer

**Example**:
```clarity
(contract-call? .synth-authenticity register-product 
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    "pharmaceuticals")
```

#### `add-genealogy-record`
Adds a new record to a product's supply chain history.

```clarity
(add-genealogy-record (product-id uint) (location (string-ascii 100)) (action (string-ascii 50)))
```

**Parameters**:
- `product-id`: ID of the product
- `location`: Current location of the product
- `action`: Description of the action (e.g., "SHIPPED", "RECEIVED")

**Returns**: `(ok true)` on success

**Example**:
```clarity
(contract-call? .synth-authenticity add-genealogy-record 
    u1 
    "Distribution Center - Lagos"
    "RECEIVED")
```

#### `issue-authenticity-token`
Issues a tradeable authenticity token for a verified product.

```clarity
(issue-authenticity-token (product-id uint) (expiry-blocks uint))
```

**Parameters**:
- `product-id`: ID of the authentic product
- `expiry-blocks`: Number of blocks until token expires

**Returns**: `(ok token-id)` on success

**Requirements**:
- Caller must be the product manufacturer
- Product must have authentic status

**Example**:
```clarity
(contract-call? .synth-authenticity issue-authenticity-token u1 u144000)
```

### Validator Functions

#### `register-validator`
Registers a new validator with stake.

```clarity
(register-validator (stake-amount uint))
```

**Parameters**:
- `stake-amount`: Amount to stake (minimum 1000 micro-STX)

**Returns**: `(ok true)` on success

**Example**:
```clarity
(contract-call? .synth-authenticity register-validator u10000)
```

#### `verify-product`
Validates a product's authenticity with confidence score.

```clarity
(verify-product (product-id uint) (is-authentic-result bool) (confidence uint))
```

**Parameters**:
- `product-id`: ID of the product to verify
- `is-authentic-result`: Verification result (true = authentic)
- `confidence`: Confidence score (0-100)

**Returns**: `(ok verification-id)` with the new verification ID

**Requirements**:
- Caller must be a registered validator

**Example**:
```clarity
(contract-call? .synth-authenticity verify-product u1 true u95)
```

#### `flag-counterfeit`
Flags a product as counterfeit.

```clarity
(flag-counterfeit (product-id uint))
```

**Parameters**:
- `product-id`: ID of the counterfeit product

**Returns**: `(ok true)` on success

**Requirements**:
- Caller must be a registered validator

**Example**:
```clarity
(contract-call? .synth-authenticity flag-counterfeit u5)
```

### Token Functions

#### `transfer-authenticity-token`
Transfers an authenticity token to a new owner.

```clarity
(transfer-authenticity-token (token-id uint) (recipient principal))
```

**Parameters**:
- `token-id`: ID of the token to transfer
- `recipient`: Principal address of the new owner

**Returns**: `(ok true)` on success

**Requirements**:
- Caller must own the token
- Token must be transferable
- Token must not be expired

**Example**:
```clarity
(contract-call? .synth-authenticity transfer-authenticity-token 
    u1 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Admin Functions

#### `update-platform-fee`
Updates the platform fee (owner only).

```clarity
(update-platform-fee (new-fee uint))
```

**Parameters**:
- `new-fee`: New fee amount in micro-STX

**Returns**: `(ok true)` on success

**Requirements**:
- Caller must be contract owner

## Read-Only Functions

### `get-product`
Retrieves product information by ID.

```clarity
(get-product (product-id uint))
```

**Returns**: Product data or `none`

### `get-product-genealogy`
Retrieves a specific genealogy record for a product.

```clarity
(get-product-genealogy (product-id uint) (sequence uint))
```

**Returns**: Genealogy record or `none`

### `get-manufacturer`
Retrieves manufacturer information.

```clarity
(get-manufacturer (manufacturer principal))
```

**Returns**: Manufacturer data or `none`

### `get-validator`
Retrieves validator information.

```clarity
(get-validator (validator principal))
```

**Returns**: Validator data or `none`

### `get-authenticity-token`
Retrieves authenticity token information.

```clarity
(get-authenticity-token (token-id uint))
```

**Returns**: Token data or `none`

### `get-verification`
Retrieves verification record.

```clarity
(get-verification (verification-id uint))
```

**Returns**: Verification data or `none`

### `get-total-products`
Returns the total number of registered products.

```clarity
(get-total-products)
```

**Returns**: `(ok total-count)`

### `get-total-verifications`
Returns the total number of verifications performed.

```clarity
(get-total-verifications)
```

**Returns**: `(ok total-count)`

### `get-platform-fee`
Returns the current platform fee.

```clarity
(get-platform-fee)
```

**Returns**: `(ok fee-amount)`

### `is-authentic`
Checks if a product is marked as authentic.

```clarity
(is-authentic (product-id uint))
```

**Returns**: `(ok true)` if authentic, `(ok false)` otherwise

## Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Resource already exists
- `u103` - Unauthorized access
- `u104` - Invalid status
- `u105` - Token expired

## Use Cases

### Luxury Goods Authentication
1. Manufacturer registers and creates product with unique hash
2. Product moves through supply chain with genealogy tracking
3. Validators verify authenticity at key checkpoints
4. Consumer receives authenticity token with product
5. Token can be transferred with product ownership

### Pharmaceutical Supply Chain
1. Drug manufacturer registers each batch
2. Distributors add genealogy records at each transfer
3. Validators inspect and verify at distribution centers
4. Pharmacies verify authenticity before dispensing
5. Counterfeit detection triggers automatic flagging

### Automotive Parts Verification
1. OEM manufacturer registers genuine parts
2. Supply chain tracked from factory to dealer
3. Independent validators verify at service centers
4. Counterfeit parts flagged by validator network
5. Consumer protection through verification history

### Food Products Traceability
1. Producer registers product batches
2. Cold chain tracking through genealogy records
3. Quality validators verify at key points
4. Retailers confirm authenticity before stocking
5. Recall management through complete genealogy

## Integration Guide

### Prerequisites
- Stacks wallet with STX for transaction fees
- Access to Stacks blockchain (mainnet or testnet)
- Clarity-compatible development environment

### Deployment Steps

1. **Deploy Contract**:
```bash
clarinet deploy synth-authenticity.clar
```

2. **Register as Manufacturer**:
```clarity
(contract-call? .synth-authenticity register-manufacturer)
```

3. **Register Products**:
```clarity
(contract-call? .synth-authenticity register-product <hash> <category>)
```

4. **Set Up Validators**:
```clarity
(contract-call? .synth-authenticity register-validator <stake>)
```

### Best Practices

1. **Product Hashes**: Use strong cryptographic hashes (SHA-256 or better)
2. **Validator Staking**: Stake proportional to validation responsibility
3. **Genealogy Records**: Add records at every significant supply chain event
4. **Token Expiry**: Set appropriate expiry based on product lifecycle
5. **Verification Confidence**: Use calibrated confidence scores (0-100)

## Security Considerations

### Access Control
- Only registered manufacturers can register products
- Only registered validators can verify products
- Only token owners can transfer tokens
- Only contract owner can update platform settings

### Economic Security
- Validator staking creates economic disincentive for fraud
- Reputation system tracks validator accuracy
- Failed validations impact validator reputation

### Data Integrity
- All records are immutable once written
- Product hashes provide cryptographic verification
- Complete audit trail through genealogy tracking

## Future Enhancements

### Planned Features
- Cross-chain authentication bridge
- Zero-knowledge proof integration
- IoT sensor integration for physical fingerprinting
- Machine learning-based fraud detection
- Multi-signature validator consensus
- Dynamic stake adjustments based on reputation
- Automated compliance reporting
- Privacy-preserving homomorphic encryption

### Scalability Improvements
- Batch product registration
- Off-chain genealogy with on-chain anchoring
- Layer-2 scaling solutions
- Optimized storage patterns


---

Built with ❤️ on Stacks Blockchain
