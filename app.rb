# frozen_string_literal: true

require 'sinatra/base'
require 'sinatra/json'
require_relative 'config/database'
require_relative 'lib/encoder'
require_relative 'lib/url_validator'

class ShortLinkApp < Sinatra::Base
  helpers Sinatra::JSON

  configure do
    set :default_content_type, 'application/json'
  end

  before do
    content_type :json
  end

  post '/encode' do
    body = parse_json_body
    return body if body.is_a?(Array) # error response

    url = body['url']
    validation_error = UrlValidator.validate(url)
    if validation_error
      halt 400, json(error: validation_error)
    end

    short_code = Encoder.encode(url)
    existing = DB[:url_mappings].where(original_url: url).first

    if existing
      json(short_url: build_short_url(existing[:short_code]))
    else
      begin
        DB[:url_mappings].insert(short_code: short_code, original_url: url)
      rescue Sequel::UniqueConstraintViolation
        # Collision on short_code or concurrent insert on original_url — look up existing
        existing = DB[:url_mappings].where(original_url: url).first
        if existing
          return json(short_url: build_short_url(existing[:short_code]))
        end
        # True collision on short_code with different URL — re-hash with salt
        short_code = Encoder.encode_with_salt(url)
        DB[:url_mappings].insert(short_code: short_code, original_url: url)
      end
      json(short_url: build_short_url(short_code))
    end
  end

  post '/decode' do
    body = parse_json_body
    return body if body.is_a?(Array) # error response

    url = body['url']
    if url.nil? || url.to_s.strip.empty?
      halt 400, json(error: 'URL is required')
    end

    short_code = extract_short_code(url.to_s.strip)
    mapping = DB[:url_mappings].where(short_code: short_code).first

    if mapping
      json(original_url: mapping[:original_url])
    else
      halt 404, json(error: 'Short URL not found')
    end
  end

  error Sequel::DatabaseError do
    status 500
    json(error: 'Service unavailable')
  end

  private

  def parse_json_body
    body = request.body
    body.rewind if body.respond_to?(:rewind)
    raw = body.read

    if raw.empty?
      halt 422, json(error: "Request body must be valid JSON with a 'url' field")
    end

    JSON.parse(raw)
  rescue JSON::ParserError
    halt 422, json(error: "Request body must be valid JSON with a 'url' field")
  end

  def build_short_url(code)
    "#{request.scheme}://#{request.host_with_port}/#{code}"
  end

  def extract_short_code(value)
    if value.include?('/')
      URI.parse(value).path.split('/').last
    else
      value
    end
  rescue URI::InvalidURIError
    value
  end
end
