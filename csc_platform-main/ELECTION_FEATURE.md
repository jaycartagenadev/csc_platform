# Election Feature Documentation

This document provides a comprehensive overview of the election feature, including the voting process flow and Firestore collection structure. Use this as a reference when building the admin side.

---

## Table of Contents

1. [Overview](#overview)
2. [Firestore Collection Structure](#firestore-collection-structure)
3. [Election Status Workflow](#election-status-workflow)
4. [User Voting Flow](#user-voting-flow)
5. [Admin Management Flow](#admin-management-flow)
6. [Vote Storage & Counting](#vote-storage--counting)
7. [Key Business Rules](#key-business-rules)

---

## Overview

The election feature allows students to vote for candidates across multiple positions within an election. The system supports:

- Multiple positions per election (President, Vice President, Senators, etc.)
- Multiple candidates per position
- Single or multi-select voting per position
- Real-time vote counting
- One vote per user per election
- Vote confirmation and results viewing

---

## Firestore Collection Structure

### Collection Hierarchy

```
📁 elections (collection)
   └── 📄 {electionId} (document)
       ├── 📁 positions (subcollection)
       │   └── 📄 {positionId} (document)
       │       └── 📁 candidates (subcollection)
       │           └── 📄 {candidateId} (document)
       └── 📁 votes (subcollection)
           └── 📄 {voterId} (document)
```

---

### 1. Elections Collection

**Path**: `/elections/{electionId}`

| Field | Type | Description |
|-------|------|-------------|
| `title` | `string` | Election title (e.g., "Student Council Election 2025") |
| `description` | `string` | Detailed description of the election |
| `status` | `string` | Election status (see [Status Workflow](#election-status-workflow)) |
| `startDate` | `Timestamp` | When voting begins |
| `endDate` | `Timestamp` | When voting ends |
| `voterTurnout` | `number` | Percentage (0.0 - 100.0) |
| `totalVotes` | `number` | Count of all votes cast |
| `totalVoters` | `number` | Total eligible voters |
| `numberOfCandidates` | `number` | Total candidates across all positions |
| `createdAt` | `Timestamp` | Document creation time |
| `updatedAt` | `Timestamp` | Last update time |
| `createdBy` | `string?` | Admin user ID who created |
| `updatedBy` | `string?` | Admin user ID who last updated |
| `isArchived` | `boolean` | Soft delete flag |
| `archivedAt` | `Timestamp?` | When archived |

**Example Document**:
```json
{
  "title": "Student Council Election 2025-2026",
  "description": "Annual election for student council positions",
  "status": "active",
  "startDate": "2025-01-27T08:00:00Z",
  "endDate": "2025-01-28T17:00:00Z",
  "voterTurnout": 45.5,
  "totalVotes": 455,
  "totalVoters": 1000,
  "numberOfCandidates": 12,
  "createdAt": "2025-01-20T10:00:00Z",
  "updatedAt": "2025-01-27T12:00:00Z",
  "createdBy": "admin123",
  "isArchived": false
}
```

---

### 2. Positions Subcollection

**Path**: `/elections/{electionId}/positions/{positionId}`

| Field | Type | Description |
|-------|------|-------------|
| `electionId` | `string` | Parent election reference |
| `title` | `string` | Position name (e.g., "President") |
| `description` | `string?` | Position description |
| `maxSelections` | `number` | Max candidates a voter can select (default: 1) |
| `order` | `number` | Display order (0, 1, 2...) |
| `candidateCount` | `number` | Number of candidates for this position |
| `createdAt` | `Timestamp` | Document creation time |
| `updatedAt` | `Timestamp` | Last update time |

**Example Document**:
```json
{
  "electionId": "election123",
  "title": "President",
  "description": "Student Council President",
  "maxSelections": 1,
  "order": 0,
  "candidateCount": 3,
  "createdAt": "2025-01-20T10:00:00Z",
  "updatedAt": "2025-01-20T10:00:00Z"
}
```

---

### 3. Candidates Subcollection

**Path**: `/elections/{electionId}/positions/{positionId}/candidates/{candidateId}`

| Field | Type | Description |
|-------|------|-------------|
| `electionId` | `string` | Parent election reference |
| `positionId` | `string` | Parent position reference |
| `name` | `string` | Candidate full name |
| `party` | `string?` | Party/group affiliation |
| `bio` | `string?` | Short biography |
| `platform` | `string?` | Candidate platform/manifesto |
| `photoUrl` | `string?` | Profile photo URL (Firebase Storage) |
| `votes` | `number` | Vote count (updated after voting) |
| `votePercentage` | `number` | Percentage of total votes |
| `rank` | `number` | Current ranking (1st, 2nd, 3rd...) |
| `college` | `string?` | Candidate's college |
| `department` | `string?` | Candidate's department |
| `program` | `string?` | Academic program |
| `yearLevel` | `string?` | Year level (e.g., "3rd Year") |
| `studentId` | `string?` | Student ID number |
| `academicBackground` | `string?` | Academic achievements |
| `leadershipExperience` | `string?` | Leadership history |
| `advocacyPoints` | `array<string>?` | List of advocacy points |
| `createdAt` | `Timestamp` | Document creation time |
| `updatedAt` | `Timestamp` | Last update time |

**Example Document**:
```json
{
  "electionId": "election123",
  "positionId": "position_president",
  "name": "Juan Dela Cruz",
  "party": "Progressive Student Alliance",
  "bio": "3rd year Computer Science student passionate about student welfare",
  "platform": "Focus on academic excellence and student services improvement",
  "photoUrl": "https://storage.firebase.com/...",
  "votes": 150,
  "votePercentage": 33.0,
  "rank": 1,
  "college": "College of Computer Studies",
  "department": "Computer Science",
  "program": "BS Computer Science",
  "yearLevel": "3rd Year",
  "studentId": "2022-00123",
  "leadershipExperience": "Class President (2023-2024)",
  "advocacyPoints": [
    "Extended library hours",
    "Better Wi-Fi connectivity",
    "More student activities"
  ],
  "createdAt": "2025-01-20T11:00:00Z",
  "updatedAt": "2025-01-27T12:00:00Z"
}
```

---

### 4. Votes Subcollection

**Path**: `/elections/{electionId}/votes/{voterId}`

> **Important**: The document ID is the voter's user ID, which prevents double voting.

| Field | Type | Description |
|-------|------|-------------|
| `studentId` | `string` | Voter's user ID (Firebase Auth UID) |
| `timestamp` | `Timestamp` | When vote was cast (server timestamp) |
| `selections` | `Map<String, List<String>>` | Map of positionId → list of candidateIds |

**Example Document**:
```json
{
  "studentId": "user123abc",
  "timestamp": "2025-01-27T10:30:00Z",
  "selections": {
    "position_president": ["candidate_abc"],
    "position_vicepresident": ["candidate_xyz"],
    "position_senators": ["candidate_1", "candidate_2", "candidate_3"]
  }
}
```

---

## Election Status Workflow

### Status Values

| Status | Description | Voting Allowed | Admin Actions |
|--------|-------------|----------------|---------------|
| `draft` | Election being set up | ❌ No | Edit all details |
| `upcoming` | Scheduled, not yet started | ❌ No | Edit, Cancel |
| `active` | Currently accepting votes | ✅ **Yes** | Monitor only |
| `ended` | Voting period closed | ❌ No | Start canvassing |
| `completed` | Results finalized | ❌ No | View results, Archive |
| `cancelled` | Election cancelled | ❌ No | Archive |

### Status Flow Diagram

```
┌─────────┐     ┌──────────┐     ┌─────────┐     ┌───────┐     ┌───────────┐
│  DRAFT  │ ──► │ UPCOMING │ ──► │ ACTIVE  │ ──► │ ENDED │ ──► │ COMPLETED │
└─────────┘     └──────────┘     └─────────┘     └───────┘     └───────────┘
     │               │                                               │
     │               │                                               ▼
     │               ▼                                         ┌───────────┐
     └──────────► CANCELLED ◄──────────────────────────────── │ ARCHIVED  │
                                                               └───────────┘
```

### Status Transitions

| From | To | Trigger |
|------|-----|---------|
| `draft` | `upcoming` | Admin publishes election |
| `upcoming` | `active` | `startDate` reached (automatic or manual) |
| `active` | `ended` | `endDate` reached (automatic or manual) |
| `ended` | `completed` | Admin finalizes results |
| Any | `cancelled` | Admin cancels election |
| `completed` | `archived` | Admin archives election |

---

## User Voting Flow

### Step 1: Browse Elections

```
┌──────────────────────────────────────┐
│         Elections Page               │
│  ┌────────┬──────────┬───────────┐   │
│  │ Active │ Upcoming │ Completed │   │
│  └────────┴──────────┴───────────┘   │
│                                      │
│  ┌──────────────────────────────┐   │
│  │ 🗳️ Student Council 2025      │   │
│  │ Status: Active               │   │
│  │ Ends: Jan 28, 2025           │   │
│  │ 3 positions • 12 candidates  │   │
│  └──────────────────────────────┘   │
└──────────────────────────────────────┘
```

### Step 2: View Election Details

```
┌──────────────────────────────────────┐
│ ← Election                  Results  │
├──────────────────────────────────────┤
│ Student Council Election 2025-2026   │
│ ┌────────────┐                       │
│ │  🟢 Active │                       │
│ └────────────┘                       │
│                                      │
│ 📅 Starts: Jan 27, 2025 8:00 AM     │
│ 📅 Ends: Jan 28, 2025 5:00 PM       │
│ 👥 Turnout: 455/1000 (45.5%)        │
│                                      │
│ ─────────────────────────────────── │
│                                      │
│ 📋 POSITIONS                         │
│                                      │
│ ▼ President (Select 1)              │
│   ○ Juan Dela Cruz                  │
│   ○ Maria Santos                    │
│   ○ Pedro Reyes                     │
│                                      │
│ ▼ Vice President (Select 1)         │
│   ○ Ana Garcia                      │
│   ○ Carlos Lopez                    │
│                                      │
│ ▼ Senators (Select up to 3)         │
│   ☐ Candidate 1                     │
│   ☐ Candidate 2                     │
│   ☐ Candidate 3                     │
│   ☐ Candidate 4                     │
│                                      │
├──────────────────────────────────────┤
│        [ Submit Vote ]               │
└──────────────────────────────────────┘
```

### Step 3: Select Candidates

- **Single-select positions** (maxSelections = 1): Radio button behavior
- **Multi-select positions** (maxSelections > 1): Checkbox behavior with limit

### Step 4: Confirmation Dialog

```
┌──────────────────────────────────────┐
│        Confirm Your Vote             │
├──────────────────────────────────────┤
│                                      │
│ President:                           │
│   ✓ Juan Dela Cruz                  │
│                                      │
│ Vice President:                      │
│   ✓ Ana Garcia                      │
│                                      │
│ Senators:                            │
│   ✓ Candidate 1                     │
│   ✓ Candidate 2                     │
│   ✓ Candidate 3                     │
│                                      │
│ ⚠️ Your vote cannot be changed      │
│    after submission.                 │
│                                      │
├──────────────────────────────────────┤
│   [ Cancel ]      [ Submit Vote ]    │
└──────────────────────────────────────┘
```

### Step 5: Vote Confirmation Page

```
┌──────────────────────────────────────┐
│                                      │
│            ✅                        │
│     Vote Successfully Cast!          │
│                                      │
│  Your vote has been recorded.        │
│                                      │
│ ─────────────────────────────────── │
│                                      │
│ You voted for:                       │
│                                      │
│ President                            │
│   • Juan Dela Cruz                  │
│                                      │
│ Vice President                       │
│   • Ana Garcia                      │
│                                      │
│ Senators                             │
│   • Candidate 1                     │
│   • Candidate 2                     │
│   • Candidate 3                     │
│                                      │
│ ─────────────────────────────────── │
│                                      │
│ ℹ️ Your vote has been recorded and  │
│   cannot be changed.                 │
│                                      │
│      [ Back to Elections ]           │
└──────────────────────────────────────┘
```

---

## Admin Management Flow

### Creating an Election

1. **Create Election Document**
   - Set title, description, dates
   - Status starts as `draft`

2. **Add Positions**
   - Create position documents in subcollection
   - Set order and maxSelections

3. **Add Candidates**
   - Create candidate documents under each position
   - Upload photos to Firebase Storage
   - Set candidate details and platform

4. **Publish Election**
   - Change status to `upcoming`
   - Election becomes visible to students

### During Voting (Active Status)

- Monitor real-time vote counts
- View voter turnout percentage
- Cannot modify election details

### After Voting Ends

1. **Review Results**
   - Verify vote counts
   - Check for any issues

2. **Finalize Results**
   - Change status to `completed`
   - Results become visible to students

3. **Archive Election**
   - Move to archived state
   - Election hidden from main list

---

## Vote Storage & Counting

### Vote Submission Process

```
1. User selects candidates for each position
                    │
                    ▼
2. User confirms selections
                    │
                    ▼
3. Check if user already voted
   (Query: /elections/{id}/votes/{userId})
                    │
         ┌─────────┴─────────┐
         │                   │
      Exists              Not Exists
         │                   │
         ▼                   ▼
   Show Error          4. Create vote document
   "Already voted"        at /elections/{id}/votes/{userId}
                              │
                              ▼
                    5. Server timestamp added
                              │
                              ▼
                    6. Navigate to confirmation
```

### Vote Document Creation

```javascript
// Firestore document creation
db.collection('elections')
  .doc(electionId)
  .collection('votes')
  .doc(userId)  // Using userId as doc ID prevents duplicates
  .set({
    studentId: userId,
    timestamp: FieldValue.serverTimestamp(),
    selections: {
      "position_president": ["candidate_abc"],
      "position_vp": ["candidate_xyz"],
      "position_senators": ["candidate_1", "candidate_2"]
    }
  });
```

### Vote Counting (Cloud Functions)

The admin side should implement Cloud Functions to:

1. **On Vote Create**: Increment candidate vote counts
2. **On Vote Delete** (if needed): Decrement counts
3. **Recalculate Percentages**: Update votePercentage for each candidate
4. **Update Rankings**: Set rank based on vote count
5. **Update Election Stats**: totalVotes, voterTurnout

---

## Key Business Rules

### Voting Rules

| Rule | Implementation |
|------|----------------|
| One vote per user per election | Document ID = User ID |
| Votes cannot be modified | No update operations on vote documents |
| Only active elections accept votes | Check `status === 'active'` |
| Respect maxSelections per position | UI enforces selection limit |
| Votes are final | No delete operations allowed |

### Security Rules (Firestore)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Elections - read for all authenticated, write for admins
    match /elections/{electionId} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.admin == true;
      
      // Positions - same as parent
      match /positions/{positionId} {
        allow read: if request.auth != null;
        allow write: if request.auth.token.admin == true;
        
        // Candidates - same as parent
        match /candidates/{candidateId} {
          allow read: if request.auth != null;
          allow write: if request.auth.token.admin == true;
        }
      }
      
      // Votes - users can create their own, admins can read all
      match /votes/{voterId} {
        allow read: if request.auth.uid == voterId || request.auth.token.admin == true;
        allow create: if request.auth.uid == voterId 
                      && !exists(/databases/$(database)/documents/elections/$(electionId)/votes/$(voterId));
        allow update, delete: if false;  // Votes cannot be modified
      }
    }
  }
}
```

### Data Validation

| Field | Validation |
|-------|------------|
| `startDate` | Must be before `endDate` |
| `maxSelections` | Must be ≥ 1 |
| `selections` | Each position must have ≤ maxSelections candidates |
| `status` | Must follow valid transitions |

---

## API Reference (Admin Operations)

### Create Election

```javascript
// POST /elections
{
  title: "Student Council Election 2025",
  description: "Annual election...",
  startDate: Timestamp,
  endDate: Timestamp,
  status: "draft"
}
```

### Add Position

```javascript
// POST /elections/{electionId}/positions
{
  title: "President",
  description: "Student Council President",
  maxSelections: 1,
  order: 0
}
```

### Add Candidate

```javascript
// POST /elections/{electionId}/positions/{positionId}/candidates
{
  name: "Juan Dela Cruz",
  party: "Progressive Alliance",
  bio: "3rd year CS student...",
  platform: "Focus on...",
  photoUrl: "https://...",
  // ... other fields
}
```

### Update Election Status

```javascript
// PATCH /elections/{electionId}
{
  status: "active"  // or "completed", "cancelled", etc.
}
```

### Get Election Results

```javascript
// GET /elections/{electionId}/results
// Returns election with all positions and candidates sorted by votes
```

---

## Summary

The election feature follows a clean hierarchical structure:

1. **Elections** contain **Positions**
2. **Positions** contain **Candidates**
3. **Votes** are stored per election with user ID as document ID

Key points for admin implementation:
- Always validate status transitions
- Use Cloud Functions for vote counting
- Implement proper security rules
- Handle real-time updates for live monitoring
- Support soft delete (archiving) for elections
