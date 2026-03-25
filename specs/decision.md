# Decision Log: URL Shortening Service (ShortLink)

**Feature Branch**: `001-url-shortening-service`
**Created**: 2026-03-25

## DEC-001: Framework Choice

**Date**: 2026-03-25
**Decision**: Use **Sinatra** as the web framework.

**Context**: The assignment allows any Ruby framework or no framework at all. The service only needs two endpoints (`/encode` and `/decode`).

**Options Considered**:

| Option | Pros | Cons |
|--------|------|------|
| Plain Ruby (no framework) | Maximum control, zero dependencies | Reinventing HTTP handling, routing, testing; more boilerplate |
| **Sinatra** (chosen) | Minimal boilerplate, built-in routing, Rack::Test for testing, trivial deployment | Adds a dependency (though very lightweight) |
| Rails (API mode) | Full-featured, familiar to many Ruby devs | Massive overkill for 2 endpoints, slow boot, heavy scaffolding |
| Roda | Very performant, tree-routing | Less commonly known, smaller community |

**Rationale**: Sinatra is the right tool for this scope. It provides just enough structure (routing, middleware, Rack compatibility) without the overhead of Rails. It signals to reviewers that the candidate can pick an appropriate tool rather than reaching for the heaviest option. Testing with `rack-test` is straightforward and well-documented.

---

## DEC-002: Persistent Storage

**Date**: 2026-03-25
**Decision**: Use **PostgreSQL** everywhere (local development, tests, and Render production).

**Context**: The assignment requires that previously encoded URLs remain decodable after a service restart. Using the same database engine across all environments eliminates behavioral differences and simplifies the stack.

**Options Considered**:

| Option | Pros | Cons |
|--------|------|------|
| Flat file (JSON/YAML) | Simplest, no dependencies | No query capability, manual read/write, concurrency issues, doesn't demonstrate DB skills |
| SQLite (local) + PostgreSQL (Render) | Zero-config locally | Two database engines, potential behavioral differences |
| SQLite everywhere | Simplest single DB | Render free tier ephemeral filesystem — data lost on redeploy |
| **PostgreSQL everywhere** (chosen) | Consistent across all environments, production-grade, persistent on Render | Requires local PostgreSQL (already available via Homebrew) |

**Rationale**: Same database everywhere means no surprises. PostgreSQL is already installed locally via Homebrew, so the setup cost is minimal. It demonstrates proper database skills, and the Render free tier provides a managed PostgreSQL instance. One connection string pattern (`DATABASE_URL`) works everywhere.

**Amendment (2026-03-25)**: Originally chose SQLite, then SQLite+PostgreSQL split. Simplified to PostgreSQL everywhere for consistency.

---

## DEC-003: HTTP Method and Request Format

**Date**: 2026-03-25
**Decision**: Use **POST with JSON body** for both `/encode` and `/decode` endpoints.

**Context**: The assignment specifies JSON responses but doesn't prescribe the HTTP method or request format.

**Options Considered**:

| Option | Pros | Cons |
|--------|------|------|
| **POST + JSON body** (chosen) | RESTful for data transformation, consistent JSON in/out, clean request structure | Slightly more setup than query params |
| GET + query parameter | Simple, browser-testable | URLs in query strings get logged, cached; not idiomatic for operations |
| Mixed (POST encode, GET decode) | Arguably more RESTful | Inconsistent API surface, more complex to document |

**Rationale**: POST with JSON body (`{"url": "..."}`) is the standard pattern for API endpoints that perform operations on submitted data. It keeps the interface consistent (JSON in, JSON out), avoids URL-encoding issues with query parameters, and prevents URLs from leaking into server access logs. Reviewers expect this convention for a modern API assignment.

---

## DEC-004: Deployment Target

**Date**: 2026-03-25
**Decision**: Use **Render** for live demo deployment.

**Context**: The assignment requires deploying to a free server for a live demo. The platform must support Ruby/Sinatra with SQLite and be simple to configure.

**Options Considered**:

| Option | Pros | Cons |
|--------|------|------|
| **Render** (chosen) | Free tier, native Ruby support, auto-deploy from GitHub, minimal config | Free tier spins down after inactivity (cold start delay) |
| Fly.io | Free tier, good performance, global edge | Docker-based, more config complexity |
| Railway | Simple deploy, good DX | Free trial credits expire |

**Rationale**: Render is the most straightforward Heroku replacement for a Ruby demo. It supports Sinatra natively, auto-deploys from a GitHub repo, and requires minimal configuration (a `render.yaml` or just a `Procfile`). The free tier's cold-start delay is acceptable for a demo that reviewers visit occasionally. Render's free PostgreSQL instance provides persistent storage (see DEC-002 amendment).

---

## DEC-005: Security Posture

**Date**: 2026-03-25
**Decision**: **Document only** -- list attack vectors and theoretical mitigations in README, no code-level mitigations beyond basic input validation (FR-006).

**Context**: The assignment requires thinking through potential attack vectors and documenting them. The question is whether to also implement defensive mitigations in code.

**Options Considered**:

| Option | Pros | Cons |
|--------|------|------|
| **Document only** (chosen) | Focused scope, shows thorough security analysis, avoids over-engineering | No runtime protection beyond basic validation |
| Document + lightweight mitigations | Demonstrates defense-in-depth | Increases scope, may not be well-tested |
| Document + heavy mitigations | Most secure | Significant scope creep for a demo assignment |

**Rationale**: The assignment asks to "think through" and "document" attack vectors -- the emphasis is on demonstrating security awareness and analytical thinking, not building a hardened production system. Thorough documentation with clear threat descriptions, impact analysis, and proposed mitigations shows more depth than a partially-implemented rate limiter. Can revisit to implement mitigations later if needed.
