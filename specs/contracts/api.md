# API Contract: URL Shortening Service (ShortLink)

**Base URL**: `http://your.domain` (or Render deployment URL)
**Content-Type**: `application/json` for all requests and responses
**Request requirement**: All requests MUST include `Content-Type: application/json` header. Requests without this header or with non-JSON bodies receive a 422 response.

---

## POST /encode

Encode a long URL into a shortened URL.

### Request

```json
{
  "url": "https://codesubmit.io/library/react"
}
```

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| url   | String | Yes      | The original URL to shorten. Must be a valid http or https URL. Maximum 2,048 characters. |

### Response — 200 OK

```json
{
  "short_url": "http://your.domain/GeAi9K"
}
```

| Field     | Type   | Description |
|-----------|--------|-------------|
| short_url | String | The shortened URL including the domain and short code. |

### Response — 400 Bad Request

Returned when the URL is missing, empty, malformed, or exceeds 2,048 characters.

```json
{
  "error": "Invalid URL: must be a valid http or https URL (max 2048 characters)"
}
```

### Response — 422 Unprocessable Entity

Returned when the JSON body is missing or unparseable.

```json
{
  "error": "Request body must be valid JSON with a 'url' field"
}
```

### Behavior Notes

- Encoding the same URL multiple times returns the same `short_url` (idempotent — FR-004).
- The short code is ~6 alphanumeric characters derived from the URL content.

---

## POST /decode

Decode a shortened URL back to the original URL.

### Request

```json
{
  "url": "http://your.domain/GeAi9K"
}
```

| Field | Type   | Required | Description |
|-------|--------|----------|-------------|
| url   | String | Yes      | The shortened URL to decode. Accepts either the full short URL (e.g., `http://your.domain/GeAi9K`) or just the short code (e.g., `GeAi9K`). The service extracts the short code by taking the last path segment of the URL, or uses the value directly if it contains no slashes. |

### Response — 200 OK

```json
{
  "original_url": "https://codesubmit.io/library/react"
}
```

| Field        | Type   | Description |
|--------------|--------|-------------|
| original_url | String | The original URL that was encoded. |

### Response — 404 Not Found

Returned when the short code does not match any stored mapping.

```json
{
  "error": "Short URL not found"
}
```

### Response — 400 Bad Request

Returned when the URL is missing or empty.

```json
{
  "error": "URL is required"
}
```

---

## Error — 500 Internal Server Error (any endpoint)

Returned when the database is unavailable or an unexpected error occurs.

```json
{
  "error": "Service unavailable"
}
```

No stack traces or internal details are exposed in production.

---

## Common Headers

All responses include:

| Header       | Value              |
|--------------|--------------------|
| Content-Type | application/json   |

## HTTP Status Code Summary

| Status | Meaning                  | When                                      |
|--------|--------------------------|-------------------------------------------|
| 200    | OK                       | Successful encode or decode               |
| 400    | Bad Request              | Missing, empty, malformed, or too-long input |
| 404    | Not Found                | Short code not found in database (decode) |
| 422    | Unprocessable Entity     | Invalid JSON body or missing Content-Type |
| 500    | Internal Server Error    | Database unavailable or unexpected error  |
