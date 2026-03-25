# Research: URL Shortening Service (ShortLink)

**Phase**: 0 — Outline & Research
**Date**: 2026-03-25

## R-001: Short Code Generation Strategy

**Decision**: Base62 encoding of a hash (SHA-256) of the original URL, truncated to 6 characters.

**Rationale**: Hashing the URL ensures idempotent encoding (same URL always produces the same short code, satisfying FR-004). Base62 (a-z, A-Z, 0-9) gives 62^6 = ~56.8 billion possible codes, which is more than sufficient for demo scale. SHA-256 provides uniform distribution to minimize collisions.

**Alternatives considered**:
- Auto-incrementing counter + Base62: Simple but leaks information about total URL count; not idempotent without a lookup-first approach.
- Random generation: Requires collision checking on every encode; not idempotent.
- MD5-based: Works but MD5 is considered cryptographically broken (not a concern here, but SHA-256 is equally easy to use).

**Capacity analysis** (6-character Base62):
- Total address space: 62^6 = **56.8 billion** unique short codes
- Birthday paradox collision probabilities:

| URLs Stored | Collision Probability |
|-------------|----------------------|
| 10,000      | ~0.0001% (negligible) |
| 100,000     | ~0.009% |
| 280,000     | ~0.1% |
| 7.5 million | ~50% (at least one collision) |

- Practical limit without collision handling: ~1 million URLs
- With collision handling (re-hash with salt): full 56.8 billion codes usable, though performance degrades as space fills
- Scaling beyond: increase code length (7 chars = 3.5 trillion, 8 chars = 218 trillion) or switch to counter-based generation

**Collision handling**: On truncation collision (two different URLs mapping to the same 6 chars), detect via unique constraint violation on insert, then re-hash with an incrementing salt. Document this strategy in the scalability section of the README.

## R-002: Sinatra Application Pattern

**Decision**: Modular Sinatra app (class-based, inheriting from `Sinatra::Base`) with `config.ru` for Rack deployment.

**Rationale**: Modular style is testable with `rack-test` (instantiate the app class directly), deployable via Rack (Render expects `config.ru`), and cleaner than the classic top-level DSL for anything beyond a trivial script.

**Alternatives considered**:
- Classic Sinatra (top-level DSL): Simpler for tiny scripts but harder to test and doesn't scale well.
- Sinatra with Padrino: Adds unnecessary complexity for 2 endpoints.

## R-003: ORM / Database Access

**Decision**: Sequel gem with PostgreSQL adapter (`pg` gem) for all environments.

**Rationale**: Sequel is lightweight, works excellently with PostgreSQL, has a clean migration system, and doesn't require Rails. It's a better fit than ActiveRecord for a Sinatra app — less magic, more explicit. Parameterized queries by default protect against SQL injection. Using PostgreSQL everywhere eliminates behavioral differences between environments.

**Gems required**:
- `sequel` — ORM
- `pg` — PostgreSQL adapter

**Environment configuration** (all via `DATABASE_URL`):
- Development: `postgres://localhost/shortlink_dev`
- Test: `postgres://localhost/shortlink_test`
- Production: `DATABASE_URL` env var from Render (managed PostgreSQL)

**Alternatives considered**:
- ActiveRecord (standalone): Heavier, Rails-oriented, more setup for Sinatra.
- Raw `pg` gem: No migration support, manual query building, higher SQL injection risk.
- SQLite locally + PostgreSQL on Render: Simpler local setup but risks behavioral differences between engines.

## R-004: Testing Approach

**Decision**: RSpec with `rack-test` for endpoint integration tests, plus unit tests for encoder and validator modules.

**Rationale**: RSpec is the Ruby community standard. `rack-test` integrates cleanly with Sinatra for HTTP-level testing without starting a server. Unit tests for the encoder ensure hash/truncation logic is correct independently of the web layer.

**Alternatives considered**:
- Minitest: Lighter but less expressive; RSpec is more commonly expected by reviewers.
- Cucumber: Overkill for 2 endpoints.

## R-005: Security Attack Vectors (Documentation Scope)

**Decision**: Document the following attack vectors in the README with descriptions, impact, and proposed mitigations:

1. **Open Redirect Abuse**: Attackers encode malicious URLs (phishing sites) behind trusted-looking short links. Mitigation: URL validation, potential blocklist, displaying destination before redirect.
2. **Short Code Enumeration/Brute Force**: Attackers iterate through short codes to discover all stored URLs. Mitigation: Rate limiting, longer codes, monitoring for sequential access patterns.
3. **Denial of Service via Mass Encoding**: Attackers flood `/encode` with requests to exhaust storage or degrade performance. Mitigation: Rate limiting, request size limits, monitoring.
4. **SQL Injection**: Malicious input in URL field targeting the database. Mitigation: Parameterized queries (Sequel provides this by default).
5. **Malicious URL Content**: URLs containing XSS payloads, javascript: schemes, or data: URIs. Mitigation: Scheme validation (allow only http/https), output encoding.
6. **Information Leakage**: Error messages or response patterns revealing internal state. Mitigation: Generic error responses, no stack traces in production.

**Rationale**: These cover the OWASP-relevant vectors specific to a URL shortener. Per DEC-005, documentation only — no code-level mitigations beyond basic input validation (FR-006).

## R-006: Scalability Considerations (Documentation Scope)

**Decision**: Document the following scalability topics in the README:

1. **Collision Problem**: As URL volume grows, 6-char Base62 codes approach collision probability. Solutions: increase code length dynamically, use counter-based generation with Base62, consistent hashing with virtual nodes.
2. **Database Scaling**: SQLite is single-writer; at scale, migrate to PostgreSQL or MySQL with read replicas. Horizontal sharding by short code prefix.
3. **Caching**: Add an in-memory cache (Redis/Memcached) for hot short codes to reduce DB reads on decode.
4. **Distributed Architecture**: Load balancer → multiple app servers → shared database. Stateless app servers allow horizontal scaling.
5. **CDN/Edge**: For high-traffic short codes, serve redirects from edge/CDN for minimal latency.

**Rationale**: Demonstrates understanding of real-world scaling challenges without implementing them. The assignment explicitly says a fully scalable system is not required.

## R-007: Render Deployment Configuration

**Decision**: Use `render.yaml` (Infrastructure as Code) with a web service + free PostgreSQL database.

**Rationale**: Render supports Ruby natively via Bundler. A `render.yaml` enables one-click deployment from GitHub. The free tier provides 512MB RAM for the web service and a free PostgreSQL instance for persistent storage. Cold starts after 15min inactivity are acceptable for a demo. Note: Render's free tier has an ephemeral filesystem — SQLite files would be wiped on redeploy, hence the PostgreSQL requirement for production.

**render.yaml resources**:
- Web service: Ruby buildpack, `bundle exec rackup config.ru -p $PORT`
- Database: Free PostgreSQL instance, `DATABASE_URL` injected automatically

**Alternatives considered**:
- Manual Render dashboard setup: Works but not reproducible.
- Docker on Render: Unnecessary complexity; native Ruby buildpack suffices.
- Fly.io with persistent volume: Supports SQLite persistence but more config complexity.

## R-008: Edge Case Resolutions

**Decision**: Document concrete behavior for each edge case identified in the spec.

1. **Re-shortening** (encoding a URL that is already a short URL from this service): Allow it. The service treats all valid http/https URLs equally. Encoding `http://your.domain/GeAi9K` creates a new mapping — it's just another URL. This avoids special-case logic and is consistent behavior.

2. **URL length limit**: Reject URLs longer than 2,048 characters with a 400 error. This matches the practical limit supported by most browsers and servers. Document in API contract.

3. **Special characters / unicode**: Accept them as-is. Ruby's URI parser handles unicode and encoded entities. The original URL is stored verbatim — no normalization. SHA-256 hashes the raw string.

4. **Concurrent requests for the same URL**: The unique index on `original_url` prevents duplicate rows. On constraint violation, retry by looking up the existing record. Sequel handles this cleanly with `INSERT ... ON CONFLICT` or rescue/retry.

5. **Corrupted / inaccessible storage**: Return 500 Internal Server Error with a generic JSON error message (`{"error": "Service unavailable"}`). No stack traces in production. Sequel raises `Sequel::DatabaseError` which the app catches.

6. **Short code space exhaustion**: At 56.8 billion possible 6-char codes, this is not a practical concern. Document in README scalability section that code length can be increased dynamically if needed.
