# Tasks: URL Shortening Service (ShortLink)

**Input**: Design documents from `/specs/001-url-shortening-service/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/

**Tests**: Included — FR-008 explicitly requires test coverage for both endpoints.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [x] T001 Create project directory structure per plan.md layout in shortlink/
- [x] T002 Initialize Ruby project with Gemfile (sinatra, sequel, pg, rspec, rack-test, puma) in shortlink/Gemfile
- [x] T003 [P] Create .ruby-version with Ruby 3.2+ in shortlink/.ruby-version
- [x] T004 [P] Create .gitignore (db/*.db, .env, vendor/bundle, coverage/) in shortlink/.gitignore
- [x] T005 Run `bundle install` to generate shortlink/Gemfile.lock

**Checkpoint**: Project skeleton exists, dependencies installed

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

- [x] T006 Create database connection setup using DATABASE_URL env var with Sequel in shortlink/config/database.rb
- [x] T007 Create Sequel migration 001_create_url_mappings with url_mappings table (id, short_code, original_url, created_at), unique indexes on short_code and original_url in shortlink/db/migrations/001_create_url_mappings.rb
- [x] T008 Create Rakefile with db:create, db:migrate, db:rollback tasks in shortlink/Rakefile
- [x] T009 Create base Sinatra modular app (Sinatra::Base subclass) with JSON content-type, error handling middleware, and 422 for invalid JSON/missing Content-Type in shortlink/app.rb
- [x] T010 Create Rack config requiring app.rb and database.rb in shortlink/config.ru
- [x] T011 Configure RSpec with rack-test, test database (shortlink_test), and database cleaner strategy in shortlink/spec/spec_helper.rb
- [x] T012 Run migrations against dev and test databases, verify tables exist

**Checkpoint**: Foundation ready — app boots, database connected, test framework configured. User story implementation can begin.

---

## Phase 3: User Story 1 — Encode a URL (Priority: P1) MVP

**Goal**: A user submits a URL to POST /encode and receives a shortened URL in JSON format. Same URL always returns the same short code (idempotent).

**Independent Test**: `curl -X POST localhost:9292/encode -H "Content-Type: application/json" -d '{"url":"https://example.com"}'` returns `{"short_url":"http://localhost:9292/AbCdEf"}`

### Tests for User Story 1

- [x] T013 [P] [US1] Write unit tests for URL validator (valid http/https, reject empty/malformed/too-long/non-http schemes) in shortlink/spec/url_validator_spec.rb
- [x] T014 [P] [US1] Write unit tests for encoder (Base62 SHA-256 truncation, deterministic output, 6-char alphanumeric) in shortlink/spec/encoder_spec.rb
- [x] T015 [US1] Write integration tests for POST /encode (valid URL returns 200 + short_url, invalid URL returns 400, missing JSON returns 422, idempotent encoding returns same short_url) in shortlink/spec/app_spec.rb

### Implementation for User Story 1

- [x] T016 [P] [US1] Implement URL validator: validate http/https scheme, non-empty, max 2048 chars in shortlink/lib/url_validator.rb
- [x] T017 [P] [US1] Implement encoder: SHA-256 hash of URL, Base62 encode, truncate to 6 chars in shortlink/lib/encoder.rb
- [x] T018 [US1] Implement POST /encode route in shortlink/app.rb: parse JSON body, validate URL, generate short code, insert into url_mappings (handle unique constraint for idempotent return), return JSON with short_url
- [x] T019 [US1] Verify all US1 tests pass (`bundle exec rspec spec/url_validator_spec.rb spec/encoder_spec.rb spec/app_spec.rb`)

**Checkpoint**: POST /encode works end-to-end. Valid URLs return short URLs, invalid input returns errors, same URL always returns same short code.

---

## Phase 4: User Story 2 — Decode a Shortened URL (Priority: P1)

**Goal**: A user submits a shortened URL to POST /decode and receives the original URL in JSON format.

**Independent Test**: Encode a URL, then `curl -X POST localhost:9292/decode -H "Content-Type: application/json" -d '{"url":"http://localhost:9292/AbCdEf"}'` returns `{"original_url":"https://example.com"}`

### Tests for User Story 2

- [x] T020 [US2] Write integration tests for POST /decode (valid short URL returns 200 + original_url, unknown short code returns 404, missing URL returns 400, accepts both full URL and bare short code) in shortlink/spec/app_spec.rb

### Implementation for User Story 2

- [x] T021 [US2] Implement short code extraction logic: parse last path segment from full URL, or use value directly if no slashes, in shortlink/app.rb (or shortlink/lib/decoder.rb helper)
- [x] T022 [US2] Implement POST /decode route in shortlink/app.rb: parse JSON body, extract short code, look up in url_mappings, return JSON with original_url or 404
- [x] T023 [US2] Verify all US2 tests pass and US1 tests still pass (`bundle exec rspec`)

**Checkpoint**: Both /encode and /decode work end-to-end. Round-trip encode→decode returns original URL.

---

## Phase 5: User Story 3 — Persistence Across Restarts (Priority: P1)

**Goal**: Previously encoded URLs are decodable after the service restarts. This is inherently satisfied by PostgreSQL, but must be verified.

**Independent Test**: Encode a URL, restart the server, decode it — original URL is returned.

### Verification for User Story 3

- [x] T024 [US3] Write integration test verifying persistence: encode a URL, close the Rack app, re-instantiate it (simulating restart), decode the same short URL, assert original URL is returned in shortlink/spec/app_spec.rb
- [x] T025 [US3] Verify all tests pass (`bundle exec rspec`)

**Checkpoint**: Persistence verified — all P1 user stories complete. Core service is fully functional.

---

## Phase 6: User Story 4 — Security Documentation (Priority: P2)

**Goal**: README documents at least 6 attack vectors with descriptions, impact analysis, and proposed mitigations per R-005.

**Independent Test**: Review README for a dedicated security section with at least 3 attack vectors (SC-005).

### Implementation for User Story 4

- [x] T026 [US4] Write Security Considerations section in shortlink/README.md documenting: (1) Open Redirect Abuse, (2) Short Code Enumeration, (3) DoS via Mass Encoding, (4) SQL Injection, (5) Malicious URL Content (javascript:/data: schemes), (6) Information Leakage

**Checkpoint**: Security documentation complete.

---

## Phase 7: User Story 5 — Scalability Documentation (Priority: P2)

**Goal**: README documents scalability considerations including the collision problem per R-006 and capacity analysis from R-001.

**Independent Test**: Review README for a scalability section addressing collision handling (SC-006).

### Implementation for User Story 5

- [x] T027 [US5] Write Scalability Considerations section in shortlink/README.md documenting: (1) Collision problem with capacity analysis table (56.8B codes, birthday paradox probabilities), (2) Database scaling (PostgreSQL read replicas, sharding), (3) Caching layer (Redis/Memcached), (4) Distributed architecture, (5) CDN/Edge for high-traffic codes

**Checkpoint**: Scalability documentation complete.

---

## Phase 8: User Story 6 — Live Demo Deployment (Priority: P3)

**Goal**: Service is deployed to Render and accessible via a public URL.

**Independent Test**: Visit the live demo URL and successfully encode + decode a URL.

### Implementation for User Story 6

- [x] T028 [US6] Create render.yaml with web service (Ruby buildpack, `bundle exec rackup config.ru -p $PORT`) and free PostgreSQL database in shortlink/render.yaml
- [x] T029 [US6] Create SETUP.md with detailed local setup instructions (prerequisites, install, create DBs, migrate, run server, run tests, curl examples) in shortlink/SETUP.md
- [ ] T030 [US6] Push to GitHub, connect Render to repo, verify deployment succeeds
- [ ] T031 [US6] Verify live demo: encode and decode a URL via the public Render URL

**Checkpoint**: Live demo accessible. All submission requirements met.

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Final quality pass across all stories

- [x] T032 [P] Write README.md overview section (project description, tech stack, quick start, API usage examples) in shortlink/README.md
- [x] T033 [P] Add 500 error handler in shortlink/app.rb: catch Sequel::DatabaseError, return generic JSON error, no stack traces in production
- [x] T034 Run full test suite, verify all tests pass (`bundle exec rspec --format documentation`)
- [x] T035 Run quickstart.md validation: follow steps from specs/001-url-shortening-service/quickstart.md end-to-end on a clean setup
- [x] T036 Final review: verify all FR requirements (FR-001 through FR-011) and success criteria (SC-001 through SC-007) are met

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — start immediately
- **Foundational (Phase 2)**: Depends on Setup (Phase 1) — BLOCKS all user stories
- **US1 Encode (Phase 3)**: Depends on Foundational (Phase 2)
- **US2 Decode (Phase 4)**: Depends on Foundational (Phase 2). Practically benefits from US1 being done first (shared patterns), but is independently testable.
- **US3 Persistence (Phase 5)**: Depends on US1 and US2 (needs both to verify round-trip)
- **US4 Security Docs (Phase 6)**: Depends on Foundational only (documentation task). Can run in parallel with US1-US3.
- **US5 Scalability Docs (Phase 7)**: Depends on Foundational only (documentation task). Can run in parallel with US1-US3.
- **US6 Deployment (Phase 8)**: Depends on US1, US2, US3 (needs working app to deploy)
- **Polish (Phase 9)**: Depends on all stories being complete

### User Story Dependencies

```
Phase 1 (Setup) → Phase 2 (Foundational)
                       │
                       ├──→ Phase 3 (US1: Encode) ──→ Phase 5 (US3: Persistence) ──→ Phase 8 (US6: Deploy)
                       ├──→ Phase 4 (US2: Decode) ──┘                                      │
                       ├──→ Phase 6 (US4: Security Docs) ─────────────────────────────────→ │
                       └──→ Phase 7 (US5: Scalability Docs) ─────────────────────────────→ │
                                                                                            ↓
                                                                                     Phase 9 (Polish)
```

### Within Each User Story

- Tests FIRST → ensure they FAIL
- Library modules (validator, encoder) before routes
- Routes before integration verification
- All story tests must pass before moving to next story

### Parallel Opportunities

- **Phase 1**: T003 and T004 can run in parallel
- **Phase 3**: T013, T014 (unit tests) in parallel; T016, T017 (lib modules) in parallel
- **Phase 6 + Phase 7**: Documentation tasks (US4, US5) can run in parallel with coding tasks (US1-US3)
- **Phase 9**: T032, T033 in parallel

---

## Parallel Example: User Story 1

```bash
# Launch unit tests in parallel:
Task: "Write unit tests for URL validator in shortlink/spec/url_validator_spec.rb"
Task: "Write unit tests for encoder in shortlink/spec/encoder_spec.rb"

# After tests written, launch lib modules in parallel:
Task: "Implement URL validator in shortlink/lib/url_validator.rb"
Task: "Implement encoder in shortlink/lib/encoder.rb"

# Then sequential: route → verify
Task: "Implement POST /encode route in shortlink/app.rb"
Task: "Verify all US1 tests pass"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL — blocks all stories)
3. Complete Phase 3: User Story 1 (Encode)
4. **STOP and VALIDATE**: POST /encode works, tests pass
5. Demo: Can encode URLs and get short codes

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add US1 (Encode) → Test → First endpoint works
3. Add US2 (Decode) → Test → Round-trip works (MVP!)
4. Add US3 (Persistence) → Test → Restart-safe
5. Add US4 + US5 (Docs) → README complete
6. Add US6 (Deploy) → Live demo available
7. Polish → Submission-ready

### Suggested Execution Order (Single Developer)

T001→T002→T003+T004→T005→T006→T007→T008→T009→T010→T011→T012 (Foundation)
→T013+T014→T015→T016+T017→T018→T019 (US1: Encode)
→T020→T021→T022→T023 (US2: Decode)
→T024→T025 (US3: Persistence)
→T026→T027 (US4+US5: Documentation — can interleave earlier)
→T028→T029→T030→T031 (US6: Deploy)
→T032+T033→T034→T035→T036 (Polish)

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story is independently completable and testable
- Tests are written FIRST per FR-008 requirement
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
