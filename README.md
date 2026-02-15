# EmissionDAO

A decentralized autonomous organization (DAO) for voting on emission reduction strategies and ecological action prioritization using oracle-fed carbon data and participatory governance on the Stacks blockchain.

## Overview

EmissionDAO is an atmospheric policy voting platform that enables communities to democratically decide on emission reduction strategies through a transparent, blockchain-based governance system. The platform integrates real-time carbon emission data from authorized oracles to inform decision-making and track the impact of implemented policies.

## Features

- **Participatory Governance**: Member-based voting system with weighted voting power
- **Proposal Management**: Create, vote on, and execute emission reduction proposals
- **Oracle Integration**: Real-time carbon emission data feeds from authorized oracles
- **Action Categorization**: Support for multiple emission reduction strategies (reforestation, renewable energy, carbon tax, etc.)
- **Transparent Voting**: All votes and proposals are recorded on-chain with full transparency
- **Quorum Requirements**: Built-in quorum thresholds ensure meaningful participation
- **Historical Tracking**: Complete audit trail of carbon data and voting history
- **Flexible Duration**: Configurable proposal voting periods (1-30 days)

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Minimum Proposal Duration**: 144 blocks (approximately 1 day)
- **Maximum Proposal Duration**: 4320 blocks (approximately 30 days)
- **Quorum Threshold**: 1000 voting power units (adjustable)

## Contract Architecture

### Data Structures

**Members**
- Voting power allocation
- Membership timestamp
- Active status tracking

**Proposals**
- Proposer identification
- Title and description (max 100/500 characters)
- Target emission reduction percentage
- Action type classification
- Vote tallies (for/against)
- Voting period boundaries
- Execution status
- Current state (active/passed/rejected/executed)

**Votes**
- Individual vote records per proposal
- Voting power snapshot
- Timestamp tracking

**Carbon Data**
- Current emission levels
- Historical data by block height
- Oracle attribution

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing utilities)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EmissionDAO
```

2. Navigate to the contract directory:
```bash
cd EmissionDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run contract checks:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the DAO

```clarity
(contract-call? .EmissionDAO initialize)
```

### Register a New Member

```clarity
(contract-call? .EmissionDAO register-member
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u100)
```

### Create a Proposal

```clarity
(contract-call? .EmissionDAO create-proposal
  "Reforestation Initiative 2026"
  "Plant 1 million trees in deforested regions to offset carbon emissions"
  u15  ;; 15% emission reduction target
  "reforestation"
  u1440)  ;; 10-day voting period
```

### Cast a Vote

```clarity
(contract-call? .EmissionDAO cast-vote
  u1     ;; proposal-id
  true)  ;; vote for
```

### Finalize a Proposal

```clarity
(contract-call? .EmissionDAO finalize-proposal u1)
```

### Execute a Passed Proposal

```clarity
(contract-call? .EmissionDAO execute-proposal u1)
```

### Update Carbon Data (Oracle Only)

```clarity
(contract-call? .EmissionDAO update-carbon-data u450000)
```

## Contract Functions Documentation

### Public Functions

#### Governance Functions

**initialize()**
- Initializes the DAO with the contract owner as the first member
- Only callable by contract owner
- Grants 1000 voting power to the owner

**register-member(member: principal, voting-power: uint)**
- Registers a new member with specified voting power
- Callable by contract owner or existing members
- Updates total governance token supply

**update-voting-power(member: principal, new-power: uint)**
- Updates a member's voting power
- Only callable by contract owner
- Adjusts total supply accordingly

**deactivate-member(member: principal)**
- Deactivates a member without removing their record
- Only callable by contract owner
- Prevents member from voting or creating proposals

#### Proposal Functions

**create-proposal(title, description, target-reduction, action-type, duration)**
- Creates a new emission reduction proposal
- Only active members can create proposals
- Duration must be between 144 and 4320 blocks
- Returns proposal ID

**cast-vote(proposal-id: uint, vote-for: bool)**
- Casts a vote on an active proposal
- Only active members can vote
- Each member can vote once per proposal
- Voting power is snapshot at vote time

**finalize-proposal(proposal-id: uint)**
- Finalizes a proposal after voting period ends
- Determines pass/fail based on quorum and majority
- Updates proposal status
- Returns whether proposal passed

**execute-proposal(proposal-id: uint)**
- Executes a passed proposal
- Only callable for proposals with "passed" status
- Marks proposal as executed
- Placeholder for actual execution logic

#### Oracle Functions

**update-carbon-data(emission-level: uint)**
- Updates current carbon emission data
- Only authorized oracles can call
- Stores data in historical record
- Records block height and oracle address

**authorize-oracle(oracle: principal)**
- Authorizes a new oracle address
- Only callable by contract owner
- Enables oracle to update carbon data

**revoke-oracle(oracle: principal)**
- Revokes oracle authorization
- Only callable by contract owner
- Prevents oracle from updating data

### Read-Only Functions

**get-proposal(proposal-id: uint)**
- Returns complete proposal details
- Returns none if proposal doesn't exist

**get-member(member: principal)**
- Returns member information and voting power
- Returns none if member doesn't exist

**get-vote(proposal-id: uint, voter: principal)**
- Returns vote details for specific proposal and voter
- Returns none if vote doesn't exist

**get-carbon-data()**
- Returns current carbon emission level
- Returns last update block height

**get-carbon-history(block: uint)**
- Returns carbon data for specific block
- Includes emission level and oracle information

**get-proposal-count()**
- Returns total number of proposals created

**is-authorized-oracle(oracle: principal)**
- Checks if address is an authorized oracle
- Returns true/false

**get-total-voting-power()**
- Returns total voting power across all members

**is-proposal-active(proposal-id: uint)**
- Checks if proposal is active and within voting period
- Returns true/false

**get-proposal-results(proposal-id: uint)**
- Returns comprehensive voting results
- Includes vote tallies, status, and quorum status

## Deployment Guide

### Devnet Deployment

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Initialize the contract:
```bash
stx call-contract <contract-address> EmissionDAO initialize
```

5. Authorize initial oracles:
```bash
stx call-contract <contract-address> EmissionDAO authorize-oracle <oracle-address>
```

## Security Considerations

### Access Control

- **Contract Owner Privileges**: The contract owner has elevated permissions including member management, voting power updates, and oracle authorization
- **Member Verification**: All voting and proposal creation requires active member status
- **Oracle Authorization**: Only pre-authorized addresses can update carbon data

### Voting Integrity

- **One Vote Per Proposal**: Each member can only vote once per proposal to prevent double voting
- **Voting Power Snapshot**: Voting power is captured at the time of vote to prevent manipulation
- **Time-Bounded Proposals**: All proposals have defined start and end blocks

### Data Integrity

- **Immutable Vote Records**: Once cast, votes cannot be changed
- **Proposal Finalization**: Proposals can only be finalized after the voting period ends
- **Execution Guards**: Only passed proposals can be executed, and only once

### Known Limitations

- **Oracle Trust**: The system relies on authorized oracles for accurate carbon data
- **Centralized Owner**: The contract owner has significant control over membership and oracles
- **Execution Logic**: The execute-proposal function currently contains placeholder logic
- **Quorum Fixed**: The quorum threshold is set as a constant and cannot be changed without contract upgrade

### Best Practices

1. **Oracle Management**: Authorize multiple independent oracles for data redundancy
2. **Member Vetting**: Carefully vet members before granting voting power
3. **Regular Audits**: Review proposal history and carbon data updates regularly
4. **Gradual Decentralization**: Consider implementing timelocks and multi-sig for owner functions
5. **Testing**: Thoroughly test all proposal types before mainnet deployment

## Error Codes

- `u100`: Owner-only function called by non-owner
- `u101`: Caller not authorized (not a member or not active)
- `u102`: Proposal not found
- `u103`: Proposal voting period has expired
- `u104`: Proposal not in active status
- `u105`: Member has already voted on this proposal
- `u106`: Invalid oracle (not authorized)
- `u107`: Invalid threshold or duration
- `u108`: Insufficient voting power

## Governance Parameters

The following parameters are defined as constants in the contract:

- **min-proposal-duration**: 144 blocks (approximately 1 day)
- **max-proposal-duration**: 4320 blocks (approximately 30 days)
- **quorum-threshold**: 1000 voting power units

These parameters can only be changed through contract upgrade.

## Contributing

Contributions are welcome. Please ensure:

1. All code follows Clarity best practices
2. Comprehensive tests are included
3. Documentation is updated accordingly
4. Security implications are considered

## License

This project is provided as-is for educational and governance purposes.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Roadmap

Future enhancements may include:

- Dynamic quorum adjustment based on total voting power
- Delegation mechanisms for voting power
- Integration with carbon credit markets
- Multi-oracle consensus mechanisms
- Proposal amendment capabilities
- Timelocked execution with cancellation periods
- On-chain reward mechanisms for proposal creators
- Integration with external policy implementation systems
