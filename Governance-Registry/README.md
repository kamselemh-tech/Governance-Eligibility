# Governance Eligibility System

A comprehensive governance voting system for the Stacks blockchain that supports multiple voter eligibility mechanisms including whitelist-based access, token holdings, NFT ownership, and hybrid criteria combinations for decentralized decision-making.

## Overview

This smart contract implements a flexible governance framework that allows organizations to create proposals with customizable voter qualification requirements. The system supports four distinct eligibility models that can be configured per proposal, enabling diverse governance structures suitable for different organizational needs.

## Features

### Multiple Eligibility Mechanisms

- **Whitelist-based**: Proposal-specific and universal voter whitelists managed by the system administrator
- **Token-based**: Voters must hold a minimum threshold of specific tokens
- **NFT-based**: Voters must own NFTs from designated collections
- **Hybrid**: Combines multiple criteria for complex governance requirements

### Proposal Management

- Create proposals with custom voting periods and eligibility requirements
- Track voting start and end heights
- Monitor affirmative and negative vote counts
- Finalize proposals to close voting periods
- Retrieve comprehensive proposal data and results

### Administrative Controls

- Designate and update system administrators
- Authorize and revoke voters for specific proposals
- Register and deregister universal voters
- Batch authorize multiple voters simultaneously
- Finalize proposals to close voting

### Security Features

- Input validation for all parameters
- Protection against invalid principals including burn address
- Vote-once enforcement per proposal
- Voting period validation
- Authorization checks for administrative functions

## Contract Structure

### Constants

- `contract-owner`: Initial deployer of the contract
- `ERR-UNAUTHORIZED-ACCESS`: Error code u100
- `ERR-PROPOSAL-DOES-NOT-EXIST`: Error code u101
- `ERR-VOTING-PERIOD-ENDED`: Error code u102
- `ERR-VOTE-ALREADY-CAST`: Error code u103
- `ERR-VOTER-NOT-ELIGIBLE`: Error code u104
- `ERR-INVALID-PROPOSAL-DATA`: Error code u105
- `ERR-INSUFFICIENT-TOKEN-BALANCE`: Error code u106
- `ERR-NFT-OWNERSHIP-REQUIRED`: Error code u107
- `ERR-INVALID-PRINCIPAL`: Error code u108
- `ERR-INVALID-STRING`: Error code u109
- `ERR-INVALID-QUALIFICATION-TYPE`: Error code u110
- `ERR-INVALID-PROPOSAL-ID`: Error code u111
- `ERR-INVALID-TOKEN-THRESHOLD`: Error code u112
- `burn-address`: Stacks burn address
- `max-token-threshold`: Maximum allowable token threshold (1,000,000,000,000)

### Data Variables

- `system-administrator`: Current administrator principal
- `current-proposal-id`: Counter for proposal IDs

### Data Maps

- `governance-proposals`: Stores all proposal data including voting parameters and results
- `proposal-specific-whitelist`: Tracks authorized voters per proposal
- `universal-voter-whitelist`: Tracks globally authorized voters
- `voter-ballot-records`: Records individual vote choices and timestamps
- `token-qualification-parameters`: Stores token-based eligibility criteria
- `nft-qualification-parameters`: Stores NFT-based eligibility criteria

## Public Functions

### Administrative Functions

#### update-system-administrator

Updates the system administrator to a new principal.

**Parameters:**
- `new-administrator` (principal): The new administrator address

**Authorization:** Current system administrator only

**Returns:** (response bool uint)

**Example:**
```clarity
(contract-call? .governance-eligibility-system update-system-administrator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### register-universal-voter

Adds a voter to the universal whitelist for all proposals.

**Parameters:**
- `voter-address` (principal): The voter to register

**Authorization:** System administrator only

**Returns:** (response bool uint)

#### deregister-universal-voter

Removes a voter from the universal whitelist.

**Parameters:**
- `voter-address` (principal): The voter to remove

**Authorization:** System administrator only

**Returns:** (response bool uint)

#### authorize-proposal-voter

Authorizes a specific voter for a specific proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to authorize

**Authorization:** System administrator only

**Returns:** (response bool uint)

#### revoke-proposal-voter

Revokes authorization for a specific voter on a specific proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to revoke

**Authorization:** System administrator only

**Returns:** (response bool uint)

#### batch-authorize-voters

Registers multiple voters to the universal whitelist in a single transaction.

**Parameters:**
- `proposal-id` (uint): The proposal ID (for validation)
- `voter-addresses` (list 50 principal): List of up to 50 voter addresses

**Authorization:** System administrator only

**Returns:** (response bool uint)

**Example:**
```clarity
(contract-call? .governance-eligibility-system batch-authorize-voters u1 (list 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ8))
```

### Proposal Functions

#### initialize-governance-proposal

Creates a new governance proposal with specified parameters.

**Parameters:**
- `proposal-title` (string-ascii 100): Title of the proposal
- `proposal-details` (string-ascii 500): Detailed description
- `voting-period-length` (uint): Number of blocks for voting period
- `voter-qualification-type` (string-ascii 20): Type of eligibility ("whitelist", "token", "nft", or "hybrid")
- `minimum-token-threshold` (uint): Required token balance (if applicable)
- `nft-contract-address` (optional principal): NFT contract address (if applicable)

**Authorization:** Any user can create proposals

**Returns:** (response uint uint) - Returns the new proposal ID on success

**Example:**
```clarity
(contract-call? .governance-eligibility-system initialize-governance-proposal 
  "Budget Allocation Q4 2025"
  "Proposal to allocate 100,000 STX to marketing initiatives for Q4 2025"
  u1440
  "whitelist"
  u0
  none)
```

#### cast-ballot

Records a vote for a proposal.

**Parameters:**
- `proposal-id` (uint): The proposal to vote on
- `ballot-choice` (bool): Vote choice (true for affirmative, false for negative)

**Authorization:** Eligible voters only (based on proposal qualification type)

**Returns:** (response bool uint)

**Validations:**
- Proposal must be active
- Current block height must be within voting period
- Voter must not have already voted
- Voter must meet eligibility requirements

**Example:**
```clarity
(contract-call? .governance-eligibility-system cast-ballot u1 true)
```

#### finalize-proposal

Closes a proposal and ends the voting period.

**Parameters:**
- `proposal-id` (uint): The proposal to finalize

**Authorization:** System administrator only

**Returns:** (response bool uint)

## Read-Only Functions

### verify-proposal-whitelist

Checks if a voter is authorized for a specific proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to check

**Returns:** bool

### verify-universal-whitelist

Checks if a voter is on the universal whitelist.

**Parameters:**
- `voter-address` (principal): The voter to check

**Returns:** bool

### validate-token-qualification

Validates if token qualification criteria exist for a proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to check

**Returns:** bool

### validate-nft-qualification

Validates if NFT qualification criteria exist for a proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to check

**Returns:** bool

### determine-voter-eligibility

Comprehensive eligibility check based on proposal qualification type.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to check

**Returns:** bool

**Example:**
```clarity
(contract-call? .governance-eligibility-system determine-voter-eligibility u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### retrieve-proposal-data

Returns complete proposal information.

**Parameters:**
- `proposal-id` (uint): The proposal ID

**Returns:** (optional {...}) - Full proposal data or none

### retrieve-ballot-record

Returns a voter's ballot information for a proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter address

**Returns:** (optional {...}) - Ballot data including choice and timestamp, or none

### calculate-proposal-results

Returns voting results for a proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID

**Returns:** (optional {...}) - Object containing affirmative votes, negative votes, participant count, and status

**Example:**
```clarity
(contract-call? .governance-eligibility-system calculate-proposal-results u1)
```

### get-current-proposal-count

Returns the total number of proposals created.

**Returns:** uint

### check-voting-participation

Checks if a voter has participated in a proposal.

**Parameters:**
- `proposal-id` (uint): The proposal ID
- `voter-address` (principal): The voter to check

**Returns:** bool

### get-system-administrator

Returns the current system administrator address.

**Returns:** principal