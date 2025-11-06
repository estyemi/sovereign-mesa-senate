# Sovereign Mesa Senate - Smart Contract

A revolutionary stake-weighted republic governance system built on Stacks blockchain using Clarity smart contracts.

## Overview

Sovereign Mesa Senate introduces a governance model that transforms traditional DAO voting through dynamic representation and expertise-based delegation. The platform creates specialized governance councils (Mesas) where members can delegate their voting power to domain experts while maintaining the ability to override decisions through direct democracy mechanisms.

## Architecture

### Tri-Token System

The contract implements three distinct token types:

1. **CITIZEN Tokens** - Basic membership and voting rights
2. **EXPERTISE Tokens** - Domain-specific voting weight amplification (per Mesa)
3. **VETO Tokens** - Absolute power to block any decision regardless of stake

### Core Components

#### Mesas (Governance Councils)
Specialized governance councils for different domains or issue categories. Each Mesa tracks:
- Name and description
- Active status
- Total expertise tokens distributed

#### Delegation System
Members can delegate their voting power to trusted experts within specific Mesas while retaining the ability to:
- Override delegations by voting directly
- Remove delegations at any time
- Track delegation chains cryptographically

#### Reputation System
Automated reputation scoring based on:
- Voting participation
- Successful vote outcomes
- Community engagement metrics

#### Proposal & Voting System
- Time-bound proposals within specific Mesas
- Voting power = CITIZEN tokens + EXPERTISE tokens (for that Mesa)
- Quadratic voting mechanisms through weighted votes
- Conviction voting through time-locked participation

## Contract Functions

### Token Management

#### `mint-citizen-tokens`
```clarity
(mint-citizen-tokens (recipient principal) (amount uint))
```
Mints CITIZEN tokens for basic membership. Only callable by contract owner.

#### `mint-expertise-tokens`
```clarity
(mint-expertise-tokens (recipient principal) (mesa-id uint) (amount uint))
```
Mints EXPERTISE tokens for specific Mesa expertise. Only callable by contract owner.

#### `mint-veto-tokens`
```clarity
(mint-veto-tokens (recipient principal) (amount uint))
```
Mints VETO tokens for veto power. Only callable by contract owner.

### Mesa Management

#### `create-mesa`
```clarity
(create-mesa (name (string-ascii 50)) (description (string-ascii 200)))
```
Creates a new governance council (Mesa). Only callable by contract owner.

**Example:**
```clarity
(contract-call? .sovereign-mesa-senate create-mesa 
  "Technical Standards" 
  "Mesa for technical protocol decisions and standards")
```

### Delegation

#### `delegate-to`
```clarity
(delegate-to (delegate principal) (mesa-id uint))
```
Delegates voting power to an expert within a specific Mesa.

**Example:**
```clarity
(contract-call? .sovereign-mesa-senate delegate-to 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
  u1)
```

#### `remove-delegation`
```clarity
(remove-delegation (mesa-id uint))
```
Removes an existing delegation for a specific Mesa.

### Proposals

#### `create-proposal`
```clarity
(create-proposal 
  (mesa-id uint) 
  (title (string-ascii 100)) 
  (description (string-ascii 500))
  (voting-duration uint))
```
Creates a new proposal within a specific Mesa.

**Example:**
```clarity
(contract-call? .sovereign-mesa-senate create-proposal 
  u1 
  "Implement New Protocol Standard"
  "This proposal suggests implementing XYZ protocol standard for better interoperability"
  u144) ;; approximately 1 day (assuming 10-minute blocks)
```

#### `cast-vote`
```clarity
(cast-vote (proposal-id uint) (support bool))
```
Casts a vote on an active proposal. Vote weight is calculated as CITIZEN + EXPERTISE tokens.

**Example:**
```clarity
;; Vote in favor
(contract-call? .sovereign-mesa-senate cast-vote u0 true)

;; Vote against
(contract-call? .sovereign-mesa-senate cast-vote u0 false)
```

#### `veto-proposal`
```clarity
(veto-proposal (proposal-id uint))
```
Exercises VETO power to block a proposal. Requires at least 1 VETO token.

#### `execute-proposal`
```clarity
(execute-proposal (proposal-id uint))
```
Executes a successful proposal after voting period ends. Requires:
- Voting period has ended
- More votes for than against
- Proposal not vetoed
- Proposal not already executed

### Query Functions

#### `get-citizen-balance`
Returns CITIZEN token balance for an account.

#### `get-expertise-balance`
Returns EXPERTISE token balance for a specific Mesa and account.

#### `get-veto-balance`
Returns VETO token balance for an account.

#### `get-voting-power`
Returns total voting power for a member in a specific Mesa (CITIZEN + EXPERTISE).

#### `get-mesa`
Returns Mesa information including name, description, active status, and total expertise.

#### `get-delegation`
Returns delegation information for a delegator and Mesa.

#### `get-reputation`
Returns reputation score for a member in a specific Mesa.

#### `get-proposal`
Returns full proposal information including votes and status.

#### `get-vote`
Returns vote information for a specific voter and proposal.

#### `has-vetoed`
Checks if a member has vetoed a specific proposal.

## Usage Workflow

### 1. Initial Setup

```clarity
;; Owner creates a Mesa
(contract-call? .sovereign-mesa-senate create-mesa 
  "Development Governance" 
  "Decisions related to protocol development")

;; Owner mints CITIZEN tokens to members
(contract-call? .sovereign-mesa-senate mint-citizen-tokens 
  'ST1MEMBER1... u1000)

;; Owner mints EXPERTISE tokens to domain experts
(contract-call? .sovereign-mesa-senate mint-expertise-tokens 
  'ST1EXPERT1... u0 u500)

;; Owner mints VETO tokens to trusted members
(contract-call? .sovereign-mesa-senate mint-veto-tokens 
  'ST1TRUSTED1... u1)
```

### 2. Delegation (Optional)

```clarity
;; Member delegates to expert in Mesa 0
(contract-call? .sovereign-mesa-senate delegate-to 
  'ST1EXPERT1... u0)
```

### 3. Proposal Creation

```clarity
;; Create proposal with 1-week voting period
(contract-call? .sovereign-mesa-senate create-proposal 
  u0 
  "Budget Allocation Q1"
  "Proposed allocation: 40% development, 30% marketing, 30% operations"
  u1008) ;; ~1 week
```

### 4. Voting

```clarity
;; Members vote based on their voting power
(contract-call? .sovereign-mesa-senate cast-vote u0 true)

;; Or veto if they have VETO tokens
(contract-call? .sovereign-mesa-senate veto-proposal u0)
```

### 5. Execution

```clarity
;; After voting period, execute if successful
(contract-call? .sovereign-mesa-senate execute-proposal u0)
```

## Key Features

### Expertise-Based Voting
- EXPERTISE tokens amplify voting weight in specific domains
- Prevents whale dominance through domain specialization
- Organic emergence of trusted delegates through reputation

### Delegation with Override
- Delegate to experts while retaining direct voting rights
- Direct votes automatically override delegations
- Transparent delegation chains

### Veto Power
- Any member with VETO tokens can block proposals
- Provides minority protection mechanism
- Prevents majority tyranny

### Reputation System
- Automated scoring based on participation and outcomes
- Tracks votes participated and successful predictions
- Builds trust in the delegate ecosystem

## Security Considerations

1. **Owner Privileges**: Token minting and Mesa creation are owner-only functions
2. **One Vote Per Proposal**: Each member can only vote once per proposal
3. **Time-Based Validation**: Proposals enforce voting periods
4. **Veto Protection**: Vetoed proposals cannot be executed
5. **Double-Vote Prevention**: Contract tracks all votes to prevent double voting

## Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Unauthorized access
- `u103` - Invalid amount
- `u104` - Resource already exists
- `u105` - Insufficient balance
- `u106` - Voting period closed
- `u107` - Voting still active
- `u108` - Already voted
- `u109` - Invalid expertise domain

## Real-World Applications

- **Professional Associations**: Managing industry standards and certifications
- **Investment Cooperatives**: Fund allocation decisions with expert input
- **Open Source Projects**: Development coordination and resource distribution
- **Municipal Governance**: Participatory budgeting with local expertise
- **Academic Institutions**: Research funding and curriculum decisions

## Development

### Prerequisites
- Stacks blockchain node or access to testnet/mainnet
- Clarinet for local testing (optional)
- Stacks wallet for deployment

### Deployment

```bash
# Using Clarinet
clarinet deploy sovereign-mesa-senate.clar

# Or deploy via Stacks CLI
stacks deploy sovereign-mesa-senate.clar
