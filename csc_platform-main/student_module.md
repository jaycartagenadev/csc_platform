# Campus Student Council Platform — Student/User Module  
*(Flutter + BLoC + Polyglot Persistence)*

## Overview

The **Student/User Module** enables students and general users to interact
with the Campus Student Council Platform. It consumes data managed by the
Admin Module while enforcing strict role-based permissions, offline
resilience, and real-time updates.

This module is optimized for:
- Announcements consumption
- Event participation and attendance
- Elections and voting
- File access
- Off-campus and offline usage

---

## Supported Roles

- **Student (default)**
- **Officer (read-heavy, limited privileges)**
- **Guest (optional, read-only)**

Role resolution occurs after Firebase Authentication and is mapped to the
PostgreSQL user record.

---

## Core Features

### 1. Authentication & Profile

- Firebase Authentication (Email / Student ID)
- Firebase UID mapped to PostgreSQL user
- Role-based feature access
- View-only user profile
- Offline login using cached credentials

---

### 2. Announcements (Read-Only)

- View published announcements
- Real-time updates via Firestore listeners
- Push notifications via FCM
- Attachment viewing and download

---

### 3. Events & Attendance

- View campus events
- QR or manual attendance check-in
- Offline-first attendance sync

---

### 4. Elections & Voting

- View elections and candidates
- Secure one-vote-per-user system
- PostgreSQL as source of truth

---

### 5. Files & Documents

- Permission-based file access
- Firebase Storage for files
- PostgreSQL metadata with Firestore fallback

---

## Flutter Project Structure

See aligned Admin architecture using BLoC, repositories, and services.

---

## Security

- Server-side validation
- Role-based permissions
- Firebase rules mirrored with PostgreSQL

---
