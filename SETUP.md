# Setup Instructions

## Prerequisites

- Ruby 3.2+ (`ruby --version`)
- Bundler (`gem install bundler`)
- PostgreSQL 14+ running locally (`brew services start postgresql@14`)

## Local Setup

```bash
# Clone the repository
git clone <repo-url>
cd oivan_assignment

# Install dependencies
bundle install

# Create databases
createdb shortlink_development
createdb shortlink_test

# Run migrations
bundle exec rake db:migrate
RACK_ENV=test bundle exec rake db:migrate
```

## Running the Server

```bash
bundle exec rackup config.ru -p 9292
```

The service will be available at `http://localhost:9292`.

## Running Tests

```bash
bundle exec rspec
```

With verbose output:
```bash
bundle exec rspec --format documentation
```

## API Usage Examples

### Encode a URL

```bash
curl -X POST http://localhost:9292/encode \
  -H "Content-Type: application/json" \
  -d '{"url": "https://codesubmit.io/library/react"}'
```

### Decode a Short URL

```bash
curl -X POST http://localhost:9292/decode \
  -H "Content-Type: application/json" \
  -d '{"url": "http://localhost:9292/AbCdEf"}'
```

### Decode Using Just the Short Code

```bash
curl -X POST http://localhost:9292/decode \
  -H "Content-Type: application/json" \
  -d '{"url": "AbCdEf"}'
```

## Deployment (Render)

1. Push the code to a GitHub repository
2. Connect the repo to [Render](https://render.com)
3. The `render.yaml` file auto-configures the web service and PostgreSQL database
4. Render will run `bundle install && bundle exec rake db:migrate` on each deploy

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DATABASE_URL` | `postgres://localhost/shortlink_<env>` | PostgreSQL connection string |
| `RACK_ENV` | `development` | Environment (development, test, production) |
| `PORT` | `9292` | Server port |
