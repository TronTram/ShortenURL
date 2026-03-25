# ShortLink — URL Shortening Service

A URL shortening service built with Ruby and Sinatra. Enter a URL like `https://codesubmit.io/library/react` and receive a short URL like `http://your.domain/GeAi9K`.

## Tech Stack

- **Language**: Ruby 3.2+
- **Framework**: Sinatra (modular)
- **Database**: PostgreSQL with Sequel ORM
- **Testing**: RSpec + rack-test
- **Server**: Puma

## API Endpoints

### POST /encode

Encode a long URL into a shortened URL.

```bash
curl -X POST http://localhost:9292/encode \
  -H "Content-Type: application/json" \
  -d '{"url": "https://codesubmit.io/library/react"}'
```

Response:
```json
{"short_url": "http://localhost:9292/GeAi9K"}
```

### POST /decode

Decode a shortened URL back to the original.

```bash
curl -X POST http://localhost:9292/decode \
  -H "Content-Type: application/json" \
  -d '{"url": "http://localhost:9292/GeAi9K"}'
```

Response:
```json
{"original_url": "https://codesubmit.io/library/react"}
```

### Error Responses

| Status | Meaning | Example |
|--------|---------|---------|
| 400 | Bad Request | Invalid, empty, or too-long URL |
| 404 | Not Found | Short code doesn't exist (decode only) |
| 422 | Unprocessable Entity | Invalid JSON body |
| 500 | Internal Server Error | Database unavailable |

---

## Security Considerations

### 1. Open Redirect Abuse

**Threat**: Attackers can encode malicious URLs (phishing sites, malware downloads) behind trusted-looking short links. Users trust the short domain and click without verifying the destination.

**Impact**: High — enables phishing campaigns, credential theft, and malware distribution.

**Mitigations**:
- URL scheme validation (only `http` and `https` allowed — blocks `javascript:`, `data:`, and other dangerous schemes)
- Display/preview the destination URL before redirecting (not implemented in this demo, but recommended for production)
- Maintain a blocklist of known malicious domains
- Report abuse mechanism for users to flag malicious short links

### 2. Short Code Enumeration / Brute Force

**Threat**: Attackers can iterate through all possible short codes (e.g., `AAAAAA` to `zzzzzz`) to discover all stored URLs, potentially exposing private or sensitive links.

**Impact**: Medium — exposes all URLs in the database. With 6-character Base62 codes, there are 56.8 billion possibilities, but automated tools can try millions per second.

**Mitigations**:
- Rate limiting on the `/decode` endpoint (e.g., 100 requests/minute per IP)
- Monitor for sequential access patterns and block suspicious IPs
- Use longer codes (8+ characters) to expand the search space
- Add request logging and alerting for unusual decode patterns
- Consider requiring authentication for bulk operations

### 3. Denial of Service via Mass Encoding

**Threat**: Attackers flood the `/encode` endpoint with requests to exhaust database storage, degrade performance, or increase hosting costs.

**Impact**: Medium — can fill disk space, slow down legitimate requests, or cause financial damage through resource consumption.

**Mitigations**:
- Rate limiting on `/encode` (e.g., 10 requests/minute per IP for unauthenticated users)
- Request body size limits (enforced: max 2,048 character URLs)
- Database storage monitoring and alerting
- CAPTCHA or proof-of-work for high-volume encoding
- IP-based throttling and blocklisting

### 4. SQL Injection

**Threat**: Malicious input in the URL field could be crafted to execute arbitrary SQL commands against the database.

**Impact**: Critical — could allow data exfiltration, modification, or deletion.

**Mitigations**:
- **Implemented**: Sequel ORM uses parameterized queries by default. All database operations use bound parameters, never string interpolation.
- Input validation rejects obviously malformed URLs before they reach the database layer
- Database user has minimal required permissions (SELECT, INSERT on `url_mappings` only)

### 5. Malicious URL Content

**Threat**: URLs containing XSS payloads, `javascript:` schemes, `data:` URIs, or encoded attacks could be stored and served to unsuspecting users.

**Impact**: Medium — if the service ever renders URLs in HTML (e.g., a preview page), stored XSS becomes possible.

**Mitigations**:
- **Implemented**: Scheme validation restricts URLs to `http` and `https` only. `javascript:`, `data:`, `ftp:`, and all other schemes are rejected.
- All API responses are JSON (no HTML rendering), eliminating reflected XSS
- URLs are stored verbatim and returned as JSON string values, which are inherently escaped
- For any future HTML rendering, apply output encoding (HTML entity escaping)

### 6. Information Leakage

**Threat**: Verbose error messages, stack traces, or response timing differences could reveal internal implementation details, database structure, or valid vs. invalid short codes.

**Impact**: Low — aids reconnaissance for more targeted attacks.

**Mitigations**:
- **Implemented**: Generic error messages (`"Service unavailable"`) for 500 errors. No stack traces in production.
- Consistent response timing regardless of whether a short code exists (both 200 and 404 return quickly)
- No version headers or framework identification in responses
- Production logging captures details server-side without exposing them to clients

---

## Scalability Considerations

### The Collision Problem

This service uses Base62-encoded SHA-256 hash truncation to generate 6-character short codes.

**Capacity Analysis:**

| Short Code Length | Address Space | 50% Collision Threshold |
|-------------------|---------------|------------------------|
| 6 characters | 56.8 billion | ~7.5 million URLs |
| 7 characters | 3.5 trillion | ~59 million URLs |
| 8 characters | 218 trillion | ~470 million URLs |

**Birthday Paradox Probabilities (6-char codes):**

| URLs Stored | Collision Probability |
|-------------|----------------------|
| 10,000 | ~0.0001% (negligible) |
| 100,000 | ~0.009% |
| 1,000,000 | ~0.9% |
| 7,500,000 | ~50% |

**Current collision handling**: On unique constraint violation during insert, the service re-hashes with an incrementing salt until a unique code is found. This is sufficient for demo scale but degrades at high volumes.

**Production solutions**:
1. **Dynamic code length**: Start with 6 characters, automatically increase to 7-8 as the database grows
2. **Counter-based generation**: Use an auto-incrementing counter converted to Base62, guaranteeing uniqueness without collision checking. Trade-off: codes are predictable (sequential)
3. **Distributed ID generation**: Use a service like Twitter Snowflake or UUID-based generation with Base62 encoding for globally unique codes without coordination

### Database Scaling

**Current**: Single PostgreSQL instance. Suitable for demo and small-scale production.

**Scaling path**:
1. **Read replicas**: Decode (read) traffic typically exceeds encode (write) traffic. Route decode queries to read replicas.
2. **Connection pooling**: Add PgBouncer between the application and database to handle more concurrent connections.
3. **Horizontal sharding**: Partition the `url_mappings` table by short code prefix (e.g., codes starting with A-M on shard 1, N-z on shard 2).
4. **Separate write/read databases**: CQRS pattern — writes go to primary, reads go to replicas with eventual consistency.

### Caching Layer

For high-traffic short codes (hot links), add an in-memory cache:

1. **Redis/Memcached**: Cache `short_code → original_url` mappings with TTL. Decode lookups check cache first, falling back to database.
2. **Cache invalidation**: URL mappings are immutable (never updated or deleted), so cache invalidation is trivial — entries can be cached indefinitely.
3. **Expected hit rate**: Follow a Zipf distribution — a small percentage of short codes receive the majority of traffic. Even a modest cache dramatically reduces database load.

### Distributed Architecture

For high availability and horizontal scaling:

```
                    ┌──────────────┐
                    │ Load Balancer│
                    └──────┬───────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
        ┌─────┴─────┐ ┌───┴──────┐ ┌──┴───────┐
        │ App Server│ │App Server│ │App Server│
        │  (Puma)   │ │ (Puma)   │ │ (Puma)   │
        └─────┬─────┘ └───┬──────┘ └──┬───────┘
              │            │            │
              └────────────┼────────────┘
                           │
                    ┌──────┴───────┐
                    │ Redis Cache  │
                    └──────┬───────┘
                           │
              ┌────────────┼────────────┐
              │                         │
        ┌─────┴──────┐          ┌──────┴─────┐
        │ PostgreSQL │          │ PostgreSQL │
        │  Primary   │──────── │  Replica   │
        └────────────┘          └────────────┘
```

The application servers are stateless (no in-memory state), so they can be horizontally scaled behind a load balancer. The database handles persistence and consistency.

### CDN / Edge Deployment

For extremely high-traffic short links, serve redirects from the edge:

1. Cache popular `short_code → URL` mappings at CDN edge nodes
2. Return 301/302 redirects directly from CDN without hitting the application
3. Long TTL is safe because mappings are immutable
4. Reduces latency from ~100ms (app server) to ~10ms (edge node)

---

## Design Decisions

- **Sinatra over Rails**: Sinatra is the right tool for a 2-endpoint service. Rails would add unnecessary complexity.
- **Sequel over ActiveRecord**: Sequel is lighter, more explicit, and works cleanly outside of Rails. Parameterized queries by default.
- **SHA-256 hash-based codes**: Deterministic encoding means the same URL always gets the same short code (idempotent). No need for separate deduplication logic.
- **PostgreSQL**: Production-grade database used consistently across all environments. Free tier available on Render.

## License

MIT
