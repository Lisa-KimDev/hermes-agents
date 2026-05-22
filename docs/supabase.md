# Supabase (Self-Hosted)

## Overview

A self-hosted Supabase instance provides the backend for PWA applications (Lisa Todo, Lisa Omnipresent, Workspace Manager). It runs as a Docker Compose stack with 13 containers, all locked to localhost access via iptables rules.

## Architecture

### Containers

The Supabase stack consists of the following 13 containers managed via Docker Compose:

| # | Container | Service | Description |
|---|-----------|---------|-------------|
| 1 | `supabase-db` | PostgreSQL 15 | Primary database |
| 2 | `supabase-rest` | PostgREST | Auto-generated REST API |
| 3 | `supabase-auth` | GoTrue | Authentication service |
| 4 | `supabase-realtime` | Realtime | WebSocket real-time subscriptions |
| 5 | `supabase-storage` | Storage | File/object storage |
| 6 | `supabase-edge-functions` | Edge Functions | Serverless functions (Deno) |
| 7 | `supabase-kong` | Kong | API gateway / reverse proxy |
| 8 | `supabase-studio` | Studio | Admin dashboard UI |
| 9 | `supabase-analytics` | Analytics | Log and event analytics |
| 10 | `supabase-meta` | Meta | Database management API |
| 11 | `supabase-pooler` | Supavisor | Connection pooler |
| 12 | `supabase-vector` | Vector (pgvector) | Vector similarity search |
| 13 | `supabase-imgproxy` | imgproxy | Image processing/resizing |

### Network Security

All Supabase ports are **locked to localhost** via iptables rules in the `DOCKER-USER` chain. External access to any Supabase service port is blocked. Only inter-container communication and localhost connections are permitted.

See [security.md](security.md) for the complete iptables ruleset.

## Database Schemas

### `todos`

Task management for Lisa Todo application.

```
Table: todos

Column        | Type                      | Nullable | Default           | Description
--------------|---------------------------|----------|-------------------|--------------------
id            | uuid                      | NO       | gen_random_uuid() | Primary key
user_id       | uuid                      | NO       |                   | FK → auth.users.id
title         | text                      | NO       |                   | Task title
created_at    | timestamptz               | NO       | now()             | Creation timestamp
completed     | boolean                   | NO       | false             | Completion status
completed_at  | timestamptz               | YES      | null              | When completed
category      | text                      | YES      | null              | Task category/tag
due_date      | date                      | YES      | null              | Due date
```

#### Row-Level Security (RLS)

```sql
-- Enable RLS
ALTER TABLE todos ENABLE ROW LEVEL SECURITY;

-- Users can only see their own todos
CREATE POLICY "Users can view own todos"
  ON todos FOR SELECT
  USING (auth.uid() = user_id);

-- Users can only insert their own todos
CREATE POLICY "Users can insert own todos"
  ON todos FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Users can only update their own todos
CREATE POLICY "Users can update own todos"
  ON todos FOR UPDATE
  USING (auth.uid() = user_id);

-- Users can only delete their own todos
CREATE POLICY "Users can delete own todos"
  ON todos FOR DELETE
  USING (auth.uid() = user_id);
```

### `generations`

AI image generation history for Lisa Omnipresent.

```
Table: generations

Column        | Type                      | Nullable | Default           | Description
--------------|---------------------------|----------|-------------------|--------------------
id            | uuid                      | NO       | gen_random_uuid() | Primary key
user_id       | uuid                      | NO       |                   | FK → auth.users.id
prompt        | text                      | NO       |                   | User's text prompt
style         | text                      | YES      | null              | Image style parameter
image_url     | text                      | YES      | null              | Generated image URL
provider      | text                      | YES      | null              | Provider (e.g., "pollinations")
width         | integer                   | YES      | null              | Image width in pixels
height        | integer                   | YES      | null              | Image height in pixels
created_at    | timestamptz               | NO       | now()             | Generation timestamp
```

#### Row-Level Security (RLS)

```sql
ALTER TABLE generations ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own generations"
  ON generations FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own generations"
  ON generations FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own generations"
  ON generations FOR DELETE
  USING (auth.uid() = user_id);
```

### `quick_links`

Quick-access bookmark links for workspace dashboard.

```
Table: quick_links

Column        | Type                      | Nullable | Default           | Description
--------------|---------------------------|----------|-------------------|--------------------
id            | uuid                      | NO       | gen_random_uuid() | Primary key
user_id       | uuid                      | NO       |                   | FK → auth.users.id
label         | text                      | NO       |                   | Display label
url           | text                      | NO       |                   | Target URL
icon          | text                      | YES      | null              | Icon name or class
sort_order    | integer                   | NO       | 0                 | Display order
created_at    | timestamptz               | NO       | now()             | Creation timestamp
```

#### Row-Level Security (RLS)

```sql
ALTER TABLE quick_links ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own quick links"
  ON quick_links FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own quick links"
  ON quick_links FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own quick links"
  ON quick_links FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own quick links"
  ON quick_links FOR DELETE
  USING (auth.uid() = user_id);
```

## Authentication

Supabase Auth (GoTrue) is configured for **email/password** authentication.

- Users sign up and sign in with email and password.
- JWT tokens are issued and validated by the GoTrue service.
- All API requests include the JWT in the `Authorization` header.
- RLS policies use `auth.uid()` to enforce per-user data isolation.

### Client-Side Auth Flow

1. User signs in via the PWA application.
2. Supabase client library sends credentials to GoTrue.
3. GoTrue validates and returns a JWT access token + refresh token.
4. Subsequent API requests include the JWT in headers.
5. PostgREST validates the JWT and applies RLS policies.

## Port Reference

| Service | Port | Description |
|---------|------|-------------|
| Kong (API Gateway) | 8000 | REST API (HTTP) |
| Kong (API Gateway) | 8443 | REST API (HTTPS) |
| Studio | 3333 | Admin dashboard |
| PostgreSQL | 5432 | Direct database access |
| Supavisor (Pooler) | 6543 | Connection pooler |

All ports are blocked externally. Access is via localhost only (see [security.md](security.md)).
