# Data Model: URL Shortening Service (ShortLink)

**Phase**: 1 — Design & Contracts
**Date**: 2026-03-25

## Entities

### URL Mapping

The core (and only) entity. Represents the relationship between an original URL and its generated short code.

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| id | Integer | Primary key, auto-increment | Internal identifier |
| short_code | String(10) | Unique, not null, indexed | The generated short code (e.g., "GeAi9K") |
| original_url | Text | Not null, indexed | The original URL submitted by the user |
| created_at | Timestamp | Not null, default: now | When the mapping was created |

### Indexes

- `unique_index(:url_mappings, :short_code)` — Fast decode lookups, enforce uniqueness
- `unique_index(:url_mappings, :original_url)` — Enforce one-to-one mapping for idempotent encoding (FR-004), prevents duplicate rows under concurrent requests

### Validation Rules

- `original_url` must be a valid URL with http or https scheme (FR-006)
- `original_url` must not be empty or null (FR-006)
- `short_code` must be alphanumeric (a-z, A-Z, 0-9), approximately 6 characters
- `short_code` must be unique across all mappings (FR-003)

### State Transitions

URL mappings are immutable once created — no update or delete operations are required by the spec. A mapping is created on first encode and read on subsequent encodes (idempotent return) and decodes.

```
[Not Exists] --encode--> [Created] --decode--> [Created] (no state change)
                              |
                              +--encode same URL--> [Created] (return existing, no new record)
```

## Migration

Single migration to create the `url_mappings` table:

```
001_create_url_mappings
  - Create table: url_mappings
  - Columns: id, short_code, original_url, created_at
  - Add unique index on short_code
  - Add unique index on original_url
```

### Concurrency Note

When two concurrent requests encode the same URL, the unique constraint on `original_url` ensures only one row is inserted. The second request hits a constraint violation, catches it, and returns the existing mapping. This is handled at the application layer via Sequel's `INSERT ... ON CONFLICT` or rescue/retry pattern.
