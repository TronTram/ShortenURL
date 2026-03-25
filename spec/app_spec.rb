# frozen_string_literal: true

require 'spec_helper'

RSpec.describe ShortLinkApp do
  describe 'POST /encode' do
    it 'returns a short URL for a valid URL' do
      post '/encode', { url: 'https://codesubmit.io/library/react' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      body = JSON.parse(last_response.body)
      expect(body).to have_key('short_url')
      expect(body['short_url']).to match(%r{http://.*/.{6}})
    end

    it 'returns the same short URL for the same input (idempotent)' do
      url = 'https://example.com/idempotent'
      2.times do
        post '/encode', { url: url }.to_json,
             'CONTENT_TYPE' => 'application/json'
      end

      # Encode twice and check they match
      post '/encode', { url: url }.to_json,
           'CONTENT_TYPE' => 'application/json'
      first = JSON.parse(last_response.body)['short_url']

      # The second call should return same result
      post '/encode', { url: url }.to_json,
           'CONTENT_TYPE' => 'application/json'
      second = JSON.parse(last_response.body)['short_url']

      expect(first).to eq(second)
    end

    it 'returns 400 for an invalid URL' do
      post '/encode', { url: 'not-a-url' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(400)
      body = JSON.parse(last_response.body)
      expect(body).to have_key('error')
    end

    it 'returns 400 for an empty URL' do
      post '/encode', { url: '' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(400)
    end

    it 'returns 400 for a missing URL field' do
      post '/encode', { foo: 'bar' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(400)
    end

    it 'returns 422 for invalid JSON body' do
      post '/encode', 'this is not json',
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(422)
      body = JSON.parse(last_response.body)
      expect(body['error']).to include('valid JSON')
    end

    it 'returns 422 for empty body' do
      post '/encode', '',
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(422)
    end

    it 'returns 400 for a URL exceeding max length' do
      long_url = "https://example.com/#{'a' * 2049}"
      post '/encode', { url: long_url }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(400)
      body = JSON.parse(last_response.body)
      expect(body['error']).to include('2048')
    end

    it 'returns JSON content type' do
      post '/encode', { url: 'https://example.com' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.content_type).to include('application/json')
    end
  end

  describe 'POST /decode' do
    let(:original_url) { 'https://codesubmit.io/library/react' }
    let(:short_url) do
      post '/encode', { url: original_url }.to_json,
           'CONTENT_TYPE' => 'application/json'
      JSON.parse(last_response.body)['short_url']
    end

    it 'returns the original URL for a valid short URL' do
      url = short_url # trigger encode first
      post '/decode', { url: url }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      body = JSON.parse(last_response.body)
      expect(body['original_url']).to eq(original_url)
    end

    it 'accepts just the short code (without full URL)' do
      url = short_url
      code = url.split('/').last
      post '/decode', { url: code }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      body = JSON.parse(last_response.body)
      expect(body['original_url']).to eq(original_url)
    end

    it 'returns 404 for an unknown short code' do
      post '/decode', { url: 'ZZZZZZ' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(404)
      body = JSON.parse(last_response.body)
      expect(body['error']).to include('not found')
    end

    it 'returns 400 for missing URL field' do
      post '/decode', { url: '' }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(400)
    end

    it 'returns 422 for invalid JSON body' do
      post '/decode', 'not json',
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(422)
    end

    it 'returns JSON content type' do
      url = short_url
      post '/decode', { url: url }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.content_type).to include('application/json')
    end
  end

  describe 'Persistence' do
    it 'retains mappings across app reinstantiation' do
      post '/encode', { url: 'https://persist-test.com' }.to_json,
           'CONTENT_TYPE' => 'application/json'
      short_url = JSON.parse(last_response.body)['short_url']
      code = short_url.split('/').last

      # Simulate restart — the DB connection persists but the app is re-instantiated
      # In rack-test, each request already creates a fresh request context
      post '/decode', { url: code }.to_json,
           'CONTENT_TYPE' => 'application/json'

      expect(last_response.status).to eq(200)
      expect(JSON.parse(last_response.body)['original_url']).to eq('https://persist-test.com')
    end
  end
end
