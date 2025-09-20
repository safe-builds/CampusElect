# CampusElect

A blockchain-based digital democracy solution for student body elections built on the Stacks blockchain using Clarity smart contracts.

## Overview

CampusElect provides a transparent, secure, and tamper-proof voting system for campus elections. It supports multiple position types (President and Representative) with comprehensive election management features including candidate registration, voter eligibility management, and real-time vote counting.

## Features

- **Secure Voting**: Blockchain-based voting ensures immutability and transparency
- **Multiple Positions**: Support for President and Representative elections
- **Voter Eligibility**: Whitelist-based voter registration system
- **Candidate Registration**: Self-registration system with manifesto support
- **Real-time Results**: Live vote counting and status tracking
- **Election Management**: Complete election lifecycle management
- **Anti-fraud Measures**: Prevents double voting and self-voting

## Smart Contract Architecture

### Data Structures

#### Elections
Stores election metadata including timing, registration deadlines, and administrative details.

#### Candidates
Manages candidate information including names, manifestos, and vote counts for each position.

#### Voters
Tracks voter participation status for each election and position.

#### Eligible Voters
Maintains a whitelist of authorized voters.

### Position Types

- `POSITION-PRESIDENT` (1): Campus President elections
- `POSITION-REPRESENTATIVE` (2): Student Representative elections

## Usage Guide

### For Election Administrators

#### 1. Create an Election
```clarity
(create-election 
    "Spring 2025 Student Elections"  ;; title
    u1000                           ;; start-block
    u2000                           ;; end-block
    u800)                           ;; registration-deadline
```

#### 2. Add Eligible Voters
```clarity
;; Single voter
(add-eligible-voter 'SP1ABC...)

;; Multiple voters
(add-eligible-voters (list 'SP1ABC... 'SP2DEF... 'SP3GHI...))
```

#### 3. End an Election
```clarity
(end-election u1)
```

### For Candidates

#### Register as a Candidate
```clarity
(register-candidate 
    u1                               ;; election-id
    u1                               ;; position (1=President, 2=Representative)
    "John Doe"                       ;; name
    "Making campus life better...")  ;; manifesto
```

### For Voters

#### Cast a Vote
```clarity
(vote 
    u1           ;; election-id
    u1           ;; position
    'SP1ABC...)  ;; candidate principal
```

## Read-Only Functions

### Get Election Information
```clarity
(get-election u1)  ;; Returns election details
```

### Check Candidate Information
```clarity
(get-candidate u1 'SP1ABC... u1)  ;; election-id, candidate, position
```

### Get All Candidates for a Position
```clarity
(get-candidates-for-position u1 u1)  ;; election-id, position
```

### Check Voting Status
```clarity
(has-voted u1 'SP1VOTER...)  ;; Returns voting status for all positions
```

### Get Election Status
```clarity
(get-election-status u1)
;; Returns: "registration-open", "registration-closed", "voting-active", or "election-ended"
```

### Get Vote Count
```clarity
(get-vote-count u1 'SP1CANDIDATE... u1)  ;; election-id, candidate, position
```

## Election Lifecycle

1. **Election Creation**: Administrator creates election with timing parameters
2. **Registration Phase**: Candidates register with names and manifestos
3. **Voting Phase**: Eligible voters cast ballots for each position
4. **Results Phase**: Real-time vote counting and result transparency
5. **Election End**: Administrator formally closes the election

## Security Features

### Access Control
- Only contract owner can create elections and manage voter eligibility
- Voter whitelist prevents unauthorized participation

### Voting Integrity
- One vote per position per voter
- Self-voting prevention
- Immutable vote records on blockchain

### Transparency
- All votes are recorded with timestamps
- Real-time vote counting
- Public candidate and election information

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Unauthorized access attempt |
| 101 | ERR-ALREADY-VOTED | Voter has already voted for this position |
| 102 | ERR-ELECTION-NOT-ACTIVE | Election is not currently active |
| 103 | ERR-CANDIDATE-NOT-FOUND | Specified candidate does not exist |
| 104 | ERR-INVALID-POSITION | Invalid position type specified |
| 105 | ERR-ALREADY-REGISTERED | Candidate already registered for this position |
| 106 | ERR-ELECTION-NOT-FOUND | Election ID does not exist |
| 107 | ERR-REGISTRATION-CLOSED | Candidate registration period has ended |
| 108 | ERR-VOTING-NOT-STARTED | Voting period has not yet begun |
| 109 | ERR-INVALID-VOTER | Voter is not eligible to participate |
| 110 | ERR-SELF-NOMINATION | Cannot vote for yourself |

## Deployment Instructions

1. Deploy the contract to Stacks blockchain
2. Initialize with appropriate election administrator
3. Configure voter whitelist
4. Create first election
5. Begin candidate registration phase

## Testing

The contract includes comprehensive validation for:
- Election timing constraints
- Voter eligibility verification
- Candidate registration requirements
- Vote casting permissions
- Anti-fraud mechanisms

## License

This smart contract is provided as-is for educational and campus election purposes. Ensure compliance with local election regulations and institutional policies.

## Version

Current version: 1.0.0

## Support

For technical issues or questions about implementation, refer to the Stacks blockchain documentation and Clarity language specification.