# Campus Student Council Platform -- Admin Module (Flutter + BLoC + Polyglot Persistence)

## Overview

The **Admin Module** of the Campus Student Council Platform provides
tools for managing elections, announcements, events, users, and files
using Flutter, BLoC, Firebase, and PostgreSQL.

------------------------------------------------------------------------

## Features

### 1. User Management

-   Create/manage student & officer accounts
-   Assign roles (Admin, Officer, Moderator)
-   Deactivate/activate users
-   View logs
-   Stored in PostgreSQL with Firestore failover

### 2. Announcement Management

-   Create announcements
-   Schedule posts
-   Attach images/files
-   Push notifications via FCM
-   Synced to Firestore when server is down

### 3. Event Management

-   Create campus events
-   Mandatory attendance tracking
-   Generate attendance reports
-   Synced with Firestore for mobile/off-campus users

### 4. Election Management

-   Create elections
-   Add party lists & candidates
-   Manage timelines
-   Real-time results analytics

### 5. File Management

-   Upload and categorize files
-   Manage permissions
-   Store metadata in PostgreSQL, files in Firebase Storage

### 6. System Settings

-   Database sync configuration
-   Local server connection status
-   Backup and role configurations

------------------------------------------------------------------------

## Authentication Flow (Firebase)

-   Login handled using Firebase Authentication
-   Firebase UID mapped to PostgreSQL user record
-   Firestore used as fallback if PostgreSQL is unavailable

------------------------------------------------------------------------

## Polyglot Persistence Architecture

### Primary: PostgreSQL

Stores: - Users, elections, events\
- Announcements, file metadata\
- System logs

### Failover: Firebase Firestore

Used when: - Local campus server is unreachable\
- User is off-campus

### Sync Strategy

-   Background sync service using BLoC + Repository
-   Queue failed operations
-   Conflict resolution: PostgreSQL is source of truth

------------------------------------------------------------------------

# Flutter Project Folder Structure (with BLoC)

    lib/
    ├── config/
    ├── core/
    │   ├── errors/
    │   ├── utils/
    │   ├── network/
    │   ├── services/
    │   │   ├── firebase_auth_service.dart
    │   │   ├── firebase_sync_service.dart
    │   │   └── postgresql_service.dart
    ├── data/
    │   ├── datasources/
    │   │   ├── postgres/
    │   │   ├── firestore/
    │   │   └── firebase_storage/
    │   ├── models/
    │   └── repositories/
    ├── domain/
    │   ├── entities/
    │   ├── usecases/
    │   └── repositories/
    ├── presentation/
    │   ├── blocs/
    │   ├── screens/
    │   └── widgets/
    └── main.dart

------------------------------------------------------------------------

## BLoC Example Structure (Announcements)

    presentation/
      blocs/
        announcement/
          announcement_bloc.dart
          announcement_event.dart
          announcement_state.dart

    data/
      repositories/
        announcement_repository.dart

    domain/
      usecases/
        create_announcement.dart
        get_announcements.dart

------------------------------------------------------------------------

## Data Sync Logic

1.  Admin performs action\
2.  BLoC triggers UseCase\
3.  Repository writes to PostgreSQL\
4.  If PostgreSQL fails → write to Firestore\
5.  Sync service retries PostgreSQL\
6.  Conflict resolved using timestamp + PostgreSQL priority
