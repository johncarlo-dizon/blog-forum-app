# Blog Forum App

A simple blog/forum application built with Flutter, using Provider for state management, go_router for navigation, and Supabase for authentication, database, and image storage.

**Live demo:** https://blog-forum-app.vercel.app
**Repository:** https://github.com/johncarlo-dizon/blog-forum-app

## Tech Stack

- **Flutter** (Web target)
- **Provider** — state management
- **go_router** — declarative routing with auth-aware redirects
- **Supabase**
  - Authentication (email/password)
  - PostgreSQL database with Row Level Security
  - Storage (post images, comment images, profile photos)
- **image_picker** — multi-image selection (web + mobile compatible)

## Features

### Authentication
- Register (email & password, no confirm password field)
- Login
- Logout
- Auth-aware routing — protected routes redirect to login when logged out

### Posts
- Public post listing with image previews and pagination (visible while logged out)
- Create post with multiple image uploads
- View post detail with full images
- Update post — edit title/content, add or remove images
- Delete post (cascades to its comments and images)

### Comments
- View comments on any post (public, visible while logged out)
- Add comment with multiple images (logged in only)
- Edit own comment — update text, add/remove images
- Delete own comment

### Profile
- Upload / replace / remove profile photo
- Update display name

## Project Structure

```
lib/
├── main.dart                 # App entry point, Supabase init, Provider setup
├── models/                   # Data models (Post, Comment, Profile)
├── providers/                # ChangeNotifier providers (Auth, Post, Comment, Profile)
├── router/                   # go_router configuration with auth redirects
├── screens/
│   ├── auth/                 # Login, Register
│   ├── posts/                # List, Detail, Form (create/edit)
│   └── profile/              # Profile screen
└── widgets/                  # Reusable widgets (PostCard, CommentTile, ImagePickerGrid)
```

## Database Schema

- `profiles` — user id, name, avatar_url (auto-created on signup via trigger)
- `posts` — user_id, title, content
- `post_images` — post_id, image_url
- `comments` — post_id, user_id, content
- `comment_images` — comment_id, image_url

All tables use Row Level Security: public read access, write access restricted to resource owners.

Storage buckets: `post-images`, `comment-images`, `profile-images` — public read, authenticated write, owner-only delete.

## Running Locally

1. Clone the repo:
   ```bash
   git clone https://github.com/johncarlo-dizon/blog-forum-app.git
   cd blog-forum-app
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. This project uses a Supabase project already configured in `lib/main.dart` (URL + anon public key — safe to expose, protected by RLS). To use your own Supabase project instead, replace the `url` and `anonKey` values in `lib/main.dart` with your own, and set up the tables, RLS policies, and storage policies described in the Database Schema section above.

4. Run:
   ```bash
   flutter run -d chrome
   ```

## Deployment

Deployed on Vercel. Build command used:
```bash
git clone https://github.com/flutter/flutter.git --depth 1 -b stable _flutter && export PATH="$PATH:$(pwd)/_flutter/bin" && flutter build web --release
```
Output directory: `build/web`

The app uses hash-based routing (`/#/...`) for go_router, so no server-side rewrite configuration is needed for deep links or page refreshes to work correctly on static hosting.