# Feature Specification: URL Shortening Service (ShortLink)

**Feature Branch**: `001-url-shortening-service`
**Created**: 2026-03-25
**Status**: Draft
**Input**: User description: "Implement a URL shortening service (ShortLink) using Ruby with /encode and /decode endpoints, persistent storage, JSON responses, tests, security analysis, and scalability documentation."

## Clarifications

### Session 2026-03-25

- Q: Should we use plain Ruby or a framework? → A: Sinatra (lightweight micro-framework, ideal fit for a small 2-endpoint API)
- Q: What persistent storage mechanism should be used? → A: SQLite (file-based relational DB, zero-config, proper SQL, easy to deploy)
- Q: What HTTP method and request format for endpoints? → A: POST with JSON body (`{"url": "..."}`) for both endpoints
- Q: Which free hosting platform for the live demo? → A: Render (free tier, native Ruby support, auto-deploy from GitHub)
- Q: Security posture — document attack vectors or also implement mitigations? → A: Document only — list attack vectors and theoretical mitigations in README, no code changes beyond basic input validation (FR-006)

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Encode a URL (Priority: P1)

A user submits a long URL to the service and receives a shortened URL in return. The shortened URL follows the format `http://your.domain/<code>` where `<code>` is a short alphanumeric string. The response is in JSON format.

**Why this priority**: Encoding is the core function of the service. Without it, there is no product.

**Independent Test**: Can be fully tested by sending a request with a URL to `/encode` and verifying a shortened URL is returned in JSON format.

**Acceptance Scenarios**:

1. **Given** the service is running, **When** a user sends a valid URL to `/encode`, **Then** the system returns a JSON response containing a shortened URL with a unique short code.
2. **Given** the service is running, **When** a user encodes the same URL twice, **Then** the system returns the same shortened URL both times (idempotent encoding).
3. **Given** the service is running, **When** a user sends an invalid or empty URL to `/encode`, **Then** the system returns a JSON error response with an appropriate error message.

---

### User Story 2 - Decode a Shortened URL (Priority: P1)

A user submits a previously shortened URL and receives the original long URL back. The response is in JSON format.

**Why this priority**: Decoding is equally essential -- the service is useless if shortened URLs cannot be resolved back to originals.

**Independent Test**: Can be fully tested by encoding a URL first, then sending the shortened URL to `/decode` and verifying the original URL is returned.

**Acceptance Scenarios**:

1. **Given** a URL has been previously encoded, **When** a user sends the shortened URL to `/decode`, **Then** the system returns a JSON response containing the original URL.
2. **Given** no URL has been encoded for a given short code, **When** a user sends an unknown shortened URL to `/decode`, **Then** the system returns a JSON error response indicating the short URL was not found.

---

### User Story 3 - Persistence Across Restarts (Priority: P1)

Previously encoded URLs remain accessible after the service is restarted. A user who encoded a URL before a restart can still decode it afterward.

**Why this priority**: The assignment explicitly requires that decoded URLs survive a restart, making this a core requirement.

**Independent Test**: Can be tested by encoding a URL, restarting the service, then decoding the same shortened URL and verifying the original is returned.

**Acceptance Scenarios**:

1. **Given** a URL has been encoded and the service is restarted, **When** a user sends the shortened URL to `/decode`, **Then** the system returns the original URL.
2. **Given** the service has never encoded any URLs and is started fresh, **When** a user attempts to decode a non-existent short URL, **Then** the system returns an appropriate error.

---

### User Story 4 - Security Documentation (Priority: P2)

The service identifies and documents potential attack vectors. The documentation covers threats such as malicious URL submission, denial-of-service through mass encoding, short code enumeration, and open redirect abuse.

**Why this priority**: Security documentation is an explicit evaluation criterion but does not block core functionality.

**Independent Test**: Can be verified by reviewing the README for documented attack vectors and any mitigations implemented.

**Acceptance Scenarios**:

1. **Given** the service documentation exists, **When** a reviewer reads the README, **Then** they find a dedicated section identifying at least 3 potential attack vectors with descriptions and mitigations.
2. **Given** a user submits a URL containing potentially malicious content, **When** the service processes it, **Then** the URL is format-validated per FR-006 (no additional runtime mitigations beyond basic validation).

---

### User Story 5 - Scalability Documentation (Priority: P2)

The service documents how the implementation could scale, particularly addressing the collision problem when generating short codes. The documentation outlines the approach for handling high volumes of URLs.

**Why this priority**: Scalability documentation is an explicit evaluation criterion, though the system need not be fully scalable for this challenge.

**Independent Test**: Can be verified by reviewing the README for a scalability section addressing collision handling and high-volume scenarios.

**Acceptance Scenarios**:

1. **Given** the service documentation exists, **When** a reviewer reads the README, **Then** they find a section discussing scalability considerations including collision avoidance strategies.

---

### User Story 6 - Live Demo Deployment (Priority: P3)

The service is deployed to a free hosting platform and accessible via a public URL for demonstration purposes.

**Why this priority**: Deployment is required for submission but does not affect the core logic or code quality.

**Independent Test**: Can be tested by visiting the live demo URL and successfully encoding and decoding a URL.

**Acceptance Scenarios**:

1. **Given** the service is deployed, **When** a reviewer visits the live demo URL, **Then** both `/encode` and `/decode` endpoints are functional and return JSON responses.

---

### Edge Cases

- What happens when a user submits a URL that is already a shortened URL from this service (re-shortening)?
- How does the system handle extremely long URLs (e.g., 10,000+ characters)?
- What happens when a user submits a URL with special characters, unicode, or encoded entities?
- How does the system handle concurrent encoding requests for the same URL?
- What happens if the persistent storage becomes corrupted or inaccessible?
- How does the system behave when the short code space approaches exhaustion?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST expose a `POST /encode` endpoint that accepts a JSON body (`{"url": "..."}`) and returns a shortened URL in JSON format.
- **FR-002**: System MUST expose a `POST /decode` endpoint that accepts a JSON body (`{"url": "..."}`) and returns the original URL in JSON format.
- **FR-003**: System MUST generate unique short codes for each distinct URL.
- **FR-004**: System MUST return the same shortened URL when the same original URL is encoded multiple times.
- **FR-005**: System MUST persist URL mappings so that previously encoded URLs can be decoded after a service restart.
- **FR-006**: System MUST validate incoming URLs before encoding (reject empty, malformed, or missing URLs).
- **FR-007**: System MUST return appropriate error responses in JSON format when invalid input is provided or a short URL is not found.
- **FR-008**: System MUST include test coverage for both `/encode` and `/decode` endpoints.
- **FR-009**: System MUST include documentation of potential attack vectors and security considerations in the README.
- **FR-010**: System MUST include documentation of scalability considerations and collision handling in the README.
- **FR-011**: System MUST include setup and run instructions in a separate markdown file.

### Key Entities

- **URL Mapping**: Represents the relationship between an original URL and its generated short code. Key attributes: original URL, short code, creation timestamp.
- **Short Code**: A compact alphanumeric identifier (e.g., "GeAi9K") that uniquely maps to an original URL.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can encode a URL and receive a shortened URL in under 1 second.
- **SC-002**: Users can decode a shortened URL and receive the original URL in under 1 second.
- **SC-003**: 100% of previously encoded URLs are retrievable after a service restart.
- **SC-004**: All provided tests pass successfully with no failures.
- **SC-005**: The README contains at least 3 documented attack vectors with mitigation strategies.
- **SC-006**: The README contains a scalability section addressing collision handling.
- **SC-007**: The service is deployable and demonstrable via a public URL.

## Assumptions

- The service is a backend API only -- no web UI is required for the core functionality.
- Ruby with Sinatra is the chosen stack; Sinatra provides lightweight routing and Rack-based testing without the overhead of a full framework.
- Persistent storage uses PostgreSQL everywhere (local, test, production on Render) for consistency across environments.
- The short code format uses alphanumeric characters (a-z, A-Z, 0-9) producing codes of approximately 6 characters.
- The service runs on a single server instance; distributed deployment is documented but not implemented.
- URL validation covers basic format checking (scheme and host present) rather than verifying URL reachability.
- The target audience for the demo is technical reviewers evaluating code quality, not end users.
