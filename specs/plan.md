# Implementation Plan: URL Shortening Service (ShortLink)

**Branch**: `001-url-shortening-service` | **Date**: 2026-03-25 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/001-url-shortening-service/spec.md`

## Summary

Build a URL shortening service (ShortLink) using Ruby/Sinatra with two POST endpoints (`/encode` and `/decode`) that accept and return JSON. URLs are persisted in SQLite so mappings survive restarts. Short codes are ~6 character alphanumeric strings. The README documents attack vectors and scalability considerations. Deployed to Render for a live demo.

## Technical Context

**Language/Version**: Ruby 3.2+
**Primary Dependencies**: Sinatra (web framework), Sequel (ORM), pg (PostgreSQL adapter), rack-test (testing HTTP), RSpec (test framework)
**Storage**: PostgreSQL everywhere (local, test, Render production) via DATABASE_URL
**Testing**: RSpec + rack-test for endpoint tests, plus unit tests for encoding logic
**Target Platform**: Linux server (Render free tier)
**Project Type**: web-service
**Performance Goals**: Sub-1-second response for encode/decode (per SC-001, SC-002)
**Constraints**: Single server instance, demo-scale, no authentication required
**Scale/Scope**: Demo application — small number of URLs, single concurrent user expected

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

No constitution file found at `.specify/memory/constitution.md`. Gate passes by default — no constraints to violate.

## Project Structure

### Documentation (this feature)

```text
specs/001-url-shortening-service/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output
│   └── api.md           # POST /encode and POST /decode contracts
├── decision.md          # Clarification decisions
├── checklists/
│   └── requirements.md  # Spec quality checklist
└── tasks.md             # Phase 2 output (/speckit.tasks)
```

### Source Code (repository root)

```text
oivan_assignment/
├── app.rb               # Sinatra application (routes, middleware)
├── config.ru            # Rack config for deployment
├── config/
│   └── database.rb      # Database connection setup (DATABASE_URL env var)
├── Gemfile              # Ruby dependencies
├── Gemfile.lock
├── .ruby-version        # Ruby version pinning (best practice)
├── Rakefile             # Tasks (db:migrate, db:create, etc.)
├── db/
│   └── migrations/      # Schema migrations (Sequel format)
├── lib/
│   ├── encoder.rb       # Short code generation logic
│   └── url_validator.rb # URL validation logic
├── spec/
│   ├── spec_helper.rb   # RSpec + rack-test setup (uses test database)
│   ├── app_spec.rb      # Endpoint integration tests
│   ├── encoder_spec.rb  # Unit tests for encoding logic
│   └── url_validator_spec.rb # Unit tests for validation
├── README.md            # Security analysis, scalability docs, overview
├── SETUP.md             # Setup and run instructions (FR-011)
├── render.yaml          # Render deployment config
└── .gitignore
```

**Structure Decision**: Single-project flat structure. Sinatra apps are conventionally flat with `lib/` for supporting classes and `spec/` for tests. No need for nested `src/` — Sinatra convention is `app.rb` at root.

## Complexity Tracking

No constitution violations to justify.
