# 📱 Student App - Firestore Database Guide

> **Purpose**: This document explains the Firestore database structure used by the CSC Platform Admin app. Use this guide to correctly fetch and display data in the student-side application.

---

## 📊 Database Overview

The Firestore database consists of the following **main collections**:

| Collection | Purpose | Access Level |
|------------|---------|--------------|
| `elections` | Election data with positions & candidates | Read for students |
| `votes` | Individual vote records | Write for students (once per election) |
| `events` | Campus events and activities | Read for students |
| `attendance` | Event attendance records | Write for students |
| `announcements` | Official announcements | Read for students |
| `users` | User/Student profiles | Read/Write own profile |
| `activities` | Audit log for system activities | Admin only |

---

## 🗳️ Elections Feature

### Collection: `elections`

**Path**: `/elections/{electionId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  title: string,              // "Student Council Election 2025"
  position: string,           // Main position title (legacy field)
  description: string,        // Detailed description
  status: string,             // "draft" | "pending" | "active" | "ended" | "canvassing" | "completed" | "archived" | "cancelled"
  startDate: Timestamp,       // Election start date/time
  endDate: Timestamp,         // Election end date/time
  voterTurnout: number,       // Percentage (0.0 - 100.0)
  totalVotes: number,         // Total votes cast
  numberOfCandidates: number, // Total candidates count
  createdAt: Timestamp,
  updatedAt: Timestamp,
  createdBy?: string,         // Admin user ID
  updatedBy?: string,
  isArchived: boolean,        // Soft delete flag
  archivedAt?: Timestamp
}
```

**Status Workflow**:
```
DRAFT → PENDING → ACTIVE → ENDED → CANVASSING → COMPLETED → ARCHIVED
                                                          ↘ CANCELLED (from any state)
```

**🎯 Student App Queries**:

```dart
// Get all active elections (available for voting)
final activeElections = await FirebaseFirestore.instance
    .collection('elections')
    .where('status', isEqualTo: 'active')
    .where('isArchived', isEqualTo: false)
    .orderBy('startDate', descending: true)
    .get();

// Get upcoming elections (pending)
final upcomingElections = await FirebaseFirestore.instance
    .collection('elections')
    .where('status', isEqualTo: 'pending')
    .where('isArchived', isEqualTo: false)
    .get();

// Get completed elections with results
final completedElections = await FirebaseFirestore.instance
    .collection('elections')
    .where('status', isEqualTo: 'completed')
    .where('isArchived', isEqualTo: false)
    .get();

// Real-time listener for election updates
FirebaseFirestore.instance
    .collection('elections')
    .where('status', isEqualTo: 'active')
    .snapshots()
    .listen((snapshot) {
      // Handle real-time updates
    });
```

---

### Subcollection: `elections/{electionId}/positions`

**Path**: `/elections/{electionId}/positions/{positionId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  electionId: string,         // Parent election reference
  title: string,              // "President", "Vice President", etc.
  description: string,        // Position description
  maxSelections: number,      // How many candidates voter can select (usually 1)
  order: number,              // Display order (0, 1, 2...)
  candidateCount: number,     // Number of candidates for this position
  createdAt: Timestamp,
  updatedAt: Timestamp,
  createdBy?: string,
  updatedBy?: string
}
```

**🎯 Student App Queries**:

```dart
// Get all positions for an election (ordered)
final positions = await FirebaseFirestore.instance
    .collection('elections')
    .doc(electionId)
    .collection('positions')
    .orderBy('order')
    .get();

// Parse positions
final positionsList = positions.docs.map((doc) {
  final data = doc.data();
  return {
    'id': doc.id,
    'title': data['title'],
    'description': data['description'],
    'maxSelections': data['maxSelections'] ?? 1,
    'order': data['order'] ?? 0,
    'candidateCount': data['candidateCount'] ?? 0,
  };
}).toList();
```

---

### Subcollection: `elections/{electionId}/positions/{positionId}/candidates`

**Path**: `/elections/{electionId}/positions/{positionId}/candidates/{candidateId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  electionId: string,         // Parent election reference
  positionId: string,         // Parent position reference
  name: string,               // "John Doe"
  party: string,              // "Independent", "Student Alliance", etc.
  bio: string,                // Candidate biography/manifesto
  photoUrl?: string,          // Profile photo URL (Firebase Storage)
  votes: number,              // Vote count (updated by Cloud Functions)
  votePercentage: number,     // Percentage of total votes
  rank: number,               // Current ranking (1st, 2nd, 3rd...)
  createdAt: Timestamp,
  updatedAt: Timestamp,
  createdBy?: string,
  updatedBy?: string
}
```

**🎯 Student App Queries**:

```dart
// Get all candidates for a specific position
final candidates = await FirebaseFirestore.instance
    .collection('elections')
    .doc(electionId)
    .collection('positions')
    .doc(positionId)
    .collection('candidates')
    .get();

// Get ALL candidates for an election (across all positions)
Future<List<Map<String, dynamic>>> getAllCandidates(String electionId) async {
  final positions = await FirebaseFirestore.instance
      .collection('elections')
      .doc(electionId)
      .collection('positions')
      .get();

  List<Map<String, dynamic>> allCandidates = [];

  for (var positionDoc in positions.docs) {
    final candidatesSnapshot = await positionDoc.reference
        .collection('candidates')
        .get();

    for (var candidateDoc in candidatesSnapshot.docs) {
      allCandidates.add({
        'id': candidateDoc.id,
        'positionId': positionDoc.id,
        'positionTitle': positionDoc.data()['title'],
        ...candidateDoc.data(),
      });
    }
  }

  return allCandidates;
}

// Get ranked candidates (for results display)
final rankedCandidates = await FirebaseFirestore.instance
    .collection('elections')
    .doc(electionId)
    .collection('positions')
    .doc(positionId)
    .collection('candidates')
    .orderBy('votes', descending: true)
    .get();
```

---

### Collection: `votes`

**Path**: `/votes/{voteId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  electionId: string,         // Election being voted on
  candidateId: string,        // Selected candidate ID
  voterId: string,            // Student's user ID (Firebase Auth UID)
  timestamp: Timestamp,       // When vote was cast
  ipAddress?: string,         // For security/audit (optional)
  deviceInfo?: string         // Device information (optional)
}
```

**⚠️ Important Rules**:
- Each student can only vote **ONCE** per election
- Votes **CANNOT** be modified or deleted after submission
- Always check if user has already voted before allowing vote

**🎯 Student App Queries**:

```dart
// Check if current user has already voted in an election
Future<bool> hasUserVoted(String electionId, String userId) async {
  final existingVote = await FirebaseFirestore.instance
      .collection('votes')
      .where('electionId', isEqualTo: electionId)
      .where('voterId', isEqualTo: userId)
      .limit(1)
      .get();
  
  return existingVote.docs.isNotEmpty;
}

// Get user's vote for an election (to show "You voted for X")
Future<Map<String, dynamic>?> getUserVote(String electionId, String userId) async {
  final voteQuery = await FirebaseFirestore.instance
      .collection('votes')
      .where('electionId', isEqualTo: electionId)
      .where('voterId', isEqualTo: userId)
      .limit(1)
      .get();
  
  if (voteQuery.docs.isEmpty) return null;
  return voteQuery.docs.first.data();
}

// Cast a vote (use transaction for safety)
Future<void> castVote({
  required String electionId,
  required String candidateId,
  required String userId,
}) async {
  await FirebaseFirestore.instance.runTransaction((transaction) async {
    // First, verify user hasn't voted
    final voteQuery = await FirebaseFirestore.instance
        .collection('votes')
        .where('electionId', isEqualTo: electionId)
        .where('voterId', isEqualTo: userId)
        .limit(1)
        .get();
    
    if (voteQuery.docs.isNotEmpty) {
      throw Exception('You have already voted in this election');
    }
    
    // Create the vote
    final voteRef = FirebaseFirestore.instance.collection('votes').doc();
    transaction.set(voteRef, {
      'electionId': electionId,
      'candidateId': candidateId,
      'voterId': userId,
      'timestamp': FieldValue.serverTimestamp(),
    });
  });
}
```

---

## 📅 Events Feature

### Collection: `events`

**Path**: `/events/{eventId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  title: string,              // "Welcome Week Orientation"
  description: string,        // Event details
  location: string,           // "Main Auditorium"
  category: string,           // "general" | "academic" | "sports" | "cultural" | "social" | "meeting" | "workshop" | "seminar" | "other"
  status: string,             // "draft" | "scheduled" | "ongoing" | "completed" | "cancelled" | "archived"
  startDateTime: Timestamp,   // Event start
  endDateTime: Timestamp,     // Event end
  isMandatory: boolean,       // Required attendance?
  maxAttendees?: number,      // Capacity limit (null = unlimited)
  targetAudience: string[],   // ["all"] or ["officers", "students"]
  imageUrl?: string,          // Event banner image
  organizer?: string,         // Organizing body/person
  createdBy: string,          // Admin user ID
  updatedBy?: string,
  createdAt: Timestamp,
  updatedAt: Timestamp,
  isArchived: boolean         // Soft delete flag
}
```

**Status Workflow**:
```
DRAFT → SCHEDULED → ONGOING → COMPLETED → ARCHIVED
                            ↘ CANCELLED
```

**Category Icons** (for UI):
| Category | Emoji |
|----------|-------|
| general | 📋 |
| academic | 📚 |
| sports | ⚽ |
| cultural | 🎭 |
| social | 🎉 |
| meeting | 📅 |
| workshop | 🔧 |
| seminar | 🎤 |
| other | 📌 |

**🎯 Student App Queries**:

```dart
// Get upcoming events
final upcomingEvents = await FirebaseFirestore.instance
    .collection('events')
    .where('status', isEqualTo: 'scheduled')
    .where('isArchived', isEqualTo: false)
    .where('startDateTime', isGreaterThan: Timestamp.now())
    .orderBy('startDateTime')
    .get();

// Get ongoing events
final ongoingEvents = await FirebaseFirestore.instance
    .collection('events')
    .where('status', isEqualTo: 'ongoing')
    .where('isArchived', isEqualTo: false)
    .get();

// Get events by category
final sportsEvents = await FirebaseFirestore.instance
    .collection('events')
    .where('category', isEqualTo: 'sports')
    .where('isArchived', isEqualTo: false)
    .orderBy('startDateTime', descending: true)
    .get();

// Get all events for calendar view
final allEvents = await FirebaseFirestore.instance
    .collection('events')
    .where('isArchived', isEqualTo: false)
    .where('startDateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
    .where('startDateTime', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
    .orderBy('startDateTime')
    .get();

// Real-time events feed
FirebaseFirestore.instance
    .collection('events')
    .where('isArchived', isEqualTo: false)
    .orderBy('startDateTime')
    .snapshots()
    .listen((snapshot) {
      // Handle updates
    });
```

---

### Subcollection: `events/{eventId}/attendance`

**Path**: `/events/{eventId}/attendance/{attendanceId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  eventId: string,            // Parent event reference
  userId: string,             // Student user ID
  userName: string,           // Student name (denormalized for display)
  userEmail?: string,         // Student email
  checkedInAt: Timestamp,     // When attendance was recorded
  checkedInBy?: string,       // Who recorded it (self or admin)
  notes?: string              // Optional notes
}
```

**🎯 Student App Queries**:

```dart
// Check if user has marked attendance
Future<bool> hasMarkedAttendance(String eventId, String userId) async {
  final attendance = await FirebaseFirestore.instance
      .collection('events')
      .doc(eventId)
      .collection('attendance')
      .where('userId', isEqualTo: userId)
      .limit(1)
      .get();
  
  return attendance.docs.isNotEmpty;
}

// Record attendance (self check-in)
Future<void> recordAttendance({
  required String eventId,
  required String userId,
  required String userName,
  String? userEmail,
}) async {
  await FirebaseFirestore.instance
      .collection('events')
      .doc(eventId)
      .collection('attendance')
      .add({
        'eventId': eventId,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'checkedInAt': FieldValue.serverTimestamp(),
        'checkedInBy': userId, // Self check-in
      });
}

// Get attendance count for an event
Future<int> getAttendanceCount(String eventId) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('events')
      .doc(eventId)
      .collection('attendance')
      .count()
      .get();
  
  return snapshot.count ?? 0;
}
```

---

## 📢 Announcements Feature

### Collection: `announcements`

**Path**: `/announcements/{announcementId}`

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  id: string,                 // Same as document ID
  title: string,              // "Important: Schedule Change"
  description: string,        // Full announcement content
  createdBy?: string,         // Admin user ID
  createdAt?: Timestamp,      // When created
  date?: Timestamp            // Display/publication date
}
```

**🎯 Student App Queries**:

```dart
// Get all announcements (most recent first)
final announcements = await FirebaseFirestore.instance
    .collection('announcements')
    .orderBy('createdAt', descending: true)
    .get();

// Get recent announcements (last 10)
final recentAnnouncements = await FirebaseFirestore.instance
    .collection('announcements')
    .orderBy('createdAt', descending: true)
    .limit(10)
    .get();

// Get announcements from specific date range
final thisWeekAnnouncements = await FirebaseFirestore.instance
    .collection('announcements')
    .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfWeek))
    .orderBy('createdAt', descending: true)
    .get();

// Real-time announcements feed
FirebaseFirestore.instance
    .collection('announcements')
    .orderBy('createdAt', descending: true)
    .limit(20)
    .snapshots()
    .listen((snapshot) {
      // Handle new announcements
    });
```

---

## 👤 Users Feature

### Collection: `users`

**Path**: `/users/{userId}`

> **Note**: The document ID should match the Firebase Auth UID

**Document Structure**:

```typescript
{
  id: string,                 // Firebase Auth UID
  name: string,               // Full name
  email: string,              // Student email
  department: string,         // "Computer Science", "Engineering", etc.
  role: string,               // "student" | "officer" | "admin"
  status: string,             // "Active" | "Inactive" | "Suspended"
  createdAt?: Timestamp,
  updatedAt?: Timestamp
}
```

**🎯 Student App Queries**:

```dart
// Get current user's profile
final userDoc = await FirebaseFirestore.instance
    .collection('users')
    .doc(FirebaseAuth.instance.currentUser!.uid)
    .get();

// Create/Update user profile on first login
Future<void> createOrUpdateUserProfile({
  required String uid,
  required String name,
  required String email,
  required String department,
}) async {
  await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .set({
        'id': uid,
        'name': name,
        'email': email,
        'department': department,
        'role': 'student',
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}

// Listen to profile changes
FirebaseFirestore.instance
    .collection('users')
    .doc(currentUserId)
    .snapshots()
    .listen((snapshot) {
      // Handle profile updates
    });
```

---

## 📈 Activities/Audit Log (Read-Only)

### Collection: `activities`

**Path**: `/activities/{activityId}`

> **Note**: This is primarily for admin dashboard. Students typically don't need to access this.

**Document Structure**:

```typescript
{
  // Document ID is auto-generated
  type: string,               // "created" | "updated" | "deleted" | "archived" | "restored" | "voted" | "statusChanged" | "other"
  entityType: string,         // "election" | "event" | "announcement" | "user"
  entityId: string,           // ID of affected entity
  entityName?: string,        // Name for display
  userId?: string,            // Who performed the action
  userName?: string,          // User name for display
  description: string,        // Human-readable description
  timestamp: Timestamp,
  metadata?: Map              // Additional context
}
```

---

## 🔒 Firestore Security Rules Reference

Here's what students can and cannot do:

| Collection | Read | Write | Notes |
|------------|------|-------|-------|
| `elections` | ✅ | ❌ | Read active/completed elections only |
| `elections/*/positions` | ✅ | ❌ | Read all positions |
| `elections/*/positions/*/candidates` | ✅ | ❌ | Read all candidates |
| `votes` | Own only | ✅ Once | Can only read own votes, write once per election |
| `events` | ✅ | ❌ | Read non-archived events |
| `events/*/attendance` | ✅ | ✅ Own | Can read all, write own attendance |
| `announcements` | ✅ | ❌ | Read all |
| `users` | Own only | ✅ Own | Can only read/write own profile |
| `activities` | ❌ | ❌ | Admin only |

---

## 📱 Recommended Data Models (Dart)

### Election Model

```dart
class Election {
  final String id;
  final String title;
  final String description;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final double voterTurnout;
  final int totalVotes;
  final bool isArchived;

  Election({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.startDate,
    required this.endDate,
    this.voterTurnout = 0.0,
    this.totalVotes = 0,
    this.isArchived = false,
  });

  factory Election.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Election(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      status: data['status'] ?? 'draft',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      voterTurnout: (data['voterTurnout'] ?? 0.0).toDouble(),
      totalVotes: data['totalVotes'] ?? 0,
      isArchived: data['isArchived'] ?? false,
    );
  }

  bool get isActive => status == 'active';
  bool get canVote => isActive && !isArchived;
}
```

### Position Model

```dart
class Position {
  final String id;
  final String electionId;
  final String title;
  final String description;
  final int maxSelections;
  final int order;
  final int candidateCount;

  Position({
    required this.id,
    required this.electionId,
    required this.title,
    required this.description,
    this.maxSelections = 1,
    this.order = 0,
    this.candidateCount = 0,
  });

  factory Position.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Position(
      id: doc.id,
      electionId: data['electionId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      maxSelections: data['maxSelections'] ?? 1,
      order: data['order'] ?? 0,
      candidateCount: data['candidateCount'] ?? 0,
    );
  }
}
```

### Candidate Model

```dart
class Candidate {
  final String id;
  final String electionId;
  final String positionId;
  final String name;
  final String party;
  final String bio;
  final String? photoUrl;
  final int votes;
  final double votePercentage;
  final int rank;

  Candidate({
    required this.id,
    required this.electionId,
    required this.positionId,
    required this.name,
    required this.party,
    required this.bio,
    this.photoUrl,
    this.votes = 0,
    this.votePercentage = 0.0,
    this.rank = 0,
  });

  factory Candidate.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Candidate(
      id: doc.id,
      electionId: data['electionId'] ?? '',
      positionId: data['positionId'] ?? '',
      name: data['name'] ?? '',
      party: data['party'] ?? '',
      bio: data['bio'] ?? '',
      photoUrl: data['photoUrl'],
      votes: data['votes'] ?? 0,
      votePercentage: (data['votePercentage'] ?? 0.0).toDouble(),
      rank: data['rank'] ?? 0,
    );
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts.last[0]}'.toUpperCase();
  }
}
```

### Event Model

```dart
class Event {
  final String id;
  final String title;
  final String description;
  final String location;
  final String category;
  final String status;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final bool isMandatory;
  final int? maxAttendees;
  final List<String> targetAudience;
  final String? imageUrl;
  final String? organizer;
  final bool isArchived;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.category,
    required this.status,
    required this.startDateTime,
    required this.endDateTime,
    this.isMandatory = false,
    this.maxAttendees,
    this.targetAudience = const ['all'],
    this.imageUrl,
    this.organizer,
    this.isArchived = false,
  });

  factory Event.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Event(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      location: data['location'] ?? '',
      category: data['category'] ?? 'general',
      status: data['status'] ?? 'draft',
      startDateTime: (data['startDateTime'] as Timestamp).toDate(),
      endDateTime: (data['endDateTime'] as Timestamp).toDate(),
      isMandatory: data['isMandatory'] ?? false,
      maxAttendees: data['maxAttendees'],
      targetAudience: List<String>.from(data['targetAudience'] ?? ['all']),
      imageUrl: data['imageUrl'],
      organizer: data['organizer'],
      isArchived: data['isArchived'] ?? false,
    );
  }

  bool get isOngoing => status == 'ongoing';
  bool get isUpcoming => status == 'scheduled';
  bool get canRegister => isUpcoming || isOngoing;
}
```

### Announcement Model

```dart
class Announcement {
  final String id;
  final String title;
  final String description;
  final DateTime? createdAt;
  final DateTime? date;

  Announcement({
    required this.id,
    required this.title,
    required this.description,
    this.createdAt,
    this.date,
  });

  factory Announcement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Announcement(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      date: data['date'] != null
          ? (data['date'] as Timestamp).toDate()
          : null,
    );
  }
}
```

---

## 📋 Firestore Indexes Required

Create these composite indexes in Firebase Console or `firestore.indexes.json`:

```json
{
  "indexes": [
    {
      "collectionGroup": "elections",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "isArchived", "order": "ASCENDING" },
        { "fieldPath": "startDate", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "events",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "isArchived", "order": "ASCENDING" },
        { "fieldPath": "startDateTime", "order": "ASCENDING" }
      ]
    },
    {
      "collectionGroup": "events",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "category", "order": "ASCENDING" },
        { "fieldPath": "isArchived", "order": "ASCENDING" },
        { "fieldPath": "startDateTime", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "votes",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "electionId", "order": "ASCENDING" },
        { "fieldPath": "voterId", "order": "ASCENDING" }
      ]
    },
    {
      "collectionGroup": "votes",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "electionId", "order": "ASCENDING" },
        { "fieldPath": "timestamp", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "announcements",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    }
  ]
}
```

---

## 🎯 Quick Reference: Collection Paths

```
📁 elections (collection)
   └── 📄 {electionId} (document)
       └── 📁 positions (subcollection)
           └── 📄 {positionId} (document)
               └── 📁 candidates (subcollection)
                   └── 📄 {candidateId} (document)

📁 votes (collection)
   └── 📄 {voteId} (document)

📁 events (collection)
   └── 📄 {eventId} (document)
       └── 📁 attendance (subcollection)
           └── 📄 {attendanceId} (document)

📁 announcements (collection)
   └── 📄 {announcementId} (document)

📁 users (collection)
   └── 📄 {userId} (document) [userId = Firebase Auth UID]

📁 activities (collection) [Admin only]
   └── 📄 {activityId} (document)
```

---

## 💡 Tips for Student App Development

1. **Always use `.where('isArchived', isEqualTo: false)`** when querying elections and events to exclude deleted items.

2. **Check election status before allowing votes** - only `active` elections can receive votes.

3. **Use transactions for voting** to prevent race conditions and double voting.

4. **Implement offline support** - Firestore has built-in offline persistence. Enable it:
   ```dart
   FirebaseFirestore.instance.settings = const Settings(
     persistenceEnabled: true,
     cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
   );
   ```

5. **Use snapshots for real-time updates** on critical data like election results and announcements.

6. **Handle Timestamp conversions** - Always convert Firestore `Timestamp` to Dart `DateTime`.

7. **Validate on client AND server** - Even with security rules, validate user input before writes.

---

*Last Updated: December 31, 2025*
*Admin App Version: Corresponding to this structure*
