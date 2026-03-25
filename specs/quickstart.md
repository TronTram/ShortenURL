# Quickstart: URL Shortening Service (ShortLink)

**Phase**: 1 — Design & Contracts
**Date**: 2026-03-25

## Prerequisites

- Ruby 3.2+ installed
- Bundler gem installed (`gem install bundler`)
- PostgreSQL 14+ running locally (`brew services start postgresql@14`)

## Setup

```bash
cd shortlink
bundle install
createdb shortlink_dev
createdb shortlink_test
bundle exec rake db:migrate
```

## Run the Server

```bash
bundle exec rackup config.ru -p 9292
```

The service will be available at `http://localhost:9292`.

## Run Tests

```bash
bundle exec rspec
```

## Quick Test (curl)

**Encode a URL:**
```bash
curl -X POST http://localhost:9292/encode \
  -H "Content-Type: application/json" \
  -d '{"url": "https://codesubmit.io/library/react"}'
```

Expected response:
```json
{"short_url": "http://localhost:9292/GeAi9K"}
```

**Decode a short URL:**
```bash
curl -X POST http://localhost:9292/decode \
  -H "Content-Type: application/json" \
  -d '{"url": "http://localhost:9292/GeAi9K"}'
```

Expected response:
```json
{"original_url": "https://codesubmit.io/library/react"}
```

## Project Structure

```
shortlink/
├── app.rb               # Sinatra application
├── config.ru            # Rack config
├── Gemfile              # Dependencies
├── Rakefile             # DB tasks
├── db/migrations/       # SQLite schema
├── lib/                 # Encoder, validator
├── spec/                # RSpec tests
├── README.md            # Security & scalability docs
└── SETUP.md             # Detailed setup instructions
```

## Key Dependencies

- **sinatra**: Web framework
- **sequel**: Database ORM
- **pg**: PostgreSQL adapter
- **rspec**: Test framework
- **rack-test**: HTTP testing for Rack apps
