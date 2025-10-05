# Questlyn Smart Contract

A decentralized mission and achievement tracking system built on the Stacks blockchain using Clarity smart contracts.

## Overview

Questlyn enables users to create, join, and track progress on quests (missions/tasks) in a fully decentralized manner. Quest givers can post quests, track progress through checkpoints, and manage availability, while adventurers can join quests and participate in completing objectives.

## Features

- **Quest Creation**: Any user can post quests with titles and objectives
- **Progress Tracking**: Quest givers can record progress at various checkpoints with cryptographic proof
- **Adventurer Management**: Users can join or abandon quests
- **Availability Control**: Quest givers can toggle quest availability
- **Guild Master Controls**: Administrative functions to manage registry operations
- **Transparent Records**: All quest data stored on-chain with verifiable history

## Contract Architecture

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `guild-master` | `tx-sender` | The contract deployer with administrative privileges |
| Error codes | `u100-u105` | Standardized error responses |

### Data Structures

#### Quests Map
Stores core quest information:
- `quest-giver`: Principal who created the quest
- `title`: Quest name (max 64 characters)
- `objective`: Quest description (max 256 characters)
- `posted-at`: Block height when quest was created
- `is-available`: Whether quest is currently accepting adventurers
- `adventurer-count`: Number of participants

#### Quest Progress Map
Tracks milestone achievements:
- `milestone`: Progress description (max 512 characters)
- `recorded-height`: Block height when progress was recorded
- `progress-proof`: SHA-256 hash proving authenticity

#### Quest Adventurers Map
Manages participant relationships:
- `joined-at`: Block height when adventurer joined
- `is-participating`: Current participation status

## Public Functions

### `post-quest`
```clarity
(post-quest (title (string-ascii 64)) (objective (string-ascii 256)))
```
Creates a new quest and assigns it a unique ID.

**Parameters:**
- `title`: Quest name (must be non-empty)
- `objective`: Quest description

**Returns:** `(ok quest-id)` on success

**Requirements:**
- Registry must be operational
- Title must not be empty

---

### `record-progress`
```clarity
(record-progress (quest-id uint) (milestone (string-ascii 512)) (checkpoint uint))
```
Records a progress milestone for a quest at a specific checkpoint.

**Parameters:**
- `quest-id`: Target quest identifier
- `milestone`: Description of progress achieved
- `checkpoint`: Checkpoint number (must be > 0)

**Returns:** `(ok true)` on success

**Requirements:**
- Must be the quest giver
- Quest must exist and be available
- Checkpoint must be greater than 0
- Milestone must not be empty

**Security:** Generates a SHA-256 proof combining milestone and checkpoint data

---

### `join-quest`
```clarity
(join-quest (quest-id uint))
```
Allows a user to join a quest as an adventurer.

**Parameters:**
- `quest-id`: Quest to join

**Returns:** `(ok true)` on success

**Requirements:**
- Quest must exist
- User must not already be participating
- Registry must be operational

**Effects:** Increments the quest's adventurer count

---

### `abandon-quest`
```clarity
(abandon-quest (quest-id uint))
```
Removes the caller from a quest's participant list.

**Parameters:**
- `quest-id`: Quest to leave

**Returns:** `(ok true)` on success

**Requirements:**
- Quest must exist
- User must be currently participating

**Effects:** Decrements the quest's adventurer count

---

### `toggle-quest-availability`
```clarity
(toggle-quest-availability (quest-id uint))
```
Switches a quest between available and unavailable states.

**Parameters:**
- `quest-id`: Quest to toggle

**Returns:** `(ok new-availability)` - the new availability state

**Requirements:**
- Must be the quest giver
- Quest must exist

---

### `toggle-registry-status`
```clarity
(toggle-registry-status)
```
Enables or disables the entire registry system.

**Returns:** `(ok new-status)` - the new operational state

**Requirements:**
- Must be the guild master (contract deployer)

## Read-Only Functions

### `get-quest-info`
Returns complete quest information for a given quest ID.

### `get-quest-progress`
Retrieves progress information for a specific quest checkpoint.

### `is-participating`
Checks if an adventurer is currently participating in a quest.

### `get-adventurer-info`
Returns detailed participation information for an adventurer.

### `get-next-quest-id`
Returns the next quest ID that will be assigned.

### `get-registry-status`
Returns whether the registry is currently operational.

### `get-guild-master`
Returns the principal address of the guild master.

### `check-quest-giver`
Verifies if a given principal is the giver of a specific quest.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| `u100` | `err-master-only` | Action requires guild master privileges |
| `u101` | `err-not-found` | Quest or record not found |
| `u102` | `err-invalid-quest` | Quest data is invalid |
| `u103` | `err-unauthorized` | Caller lacks required permissions |
| `u104` | `err-quest-exists` | Quest relationship already exists |
| `u105` | `err-invalid-checkpoint` | Checkpoint value is invalid |

## Usage Examples

### Creating a Quest
```clarity
(contract-call? .quest-registry post-quest 
  "Dragon Slayer" 
  "Defeat the ancient dragon in the Northern Mountains")
```

### Joining a Quest
```clarity
(contract-call? .quest-registry join-quest u1)
```

### Recording Progress
```clarity
(contract-call? .quest-registry record-progress 
  u1 
  "Found the dragon's lair and collected intelligence" 
  u1)
```

### Checking Quest Information
```clarity
(contract-call? .quest-registry get-quest-info u1)
```

## Security Considerations

1. **Access Control**: Quest management functions are restricted to quest givers
2. **Progress Verification**: All progress records include cryptographic proofs
3. **State Validation**: Comprehensive checks prevent invalid state transitions
4. **Registry Control**: Guild master can halt operations if needed

## Development

### Prerequisites
- Clarinet CLI for testing and deployment
- Stacks blockchain node or testnet access

### Testing
Run the contract test suite:
```bash
clarinet test
```

### Deployment
Deploy to Stacks testnet:
```bash
clarinet deploy --testnet
```