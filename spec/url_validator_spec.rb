# frozen_string_literal: true

require 'spec_helper'

RSpec.describe UrlValidator do
  describe '.validate' do
    it 'returns nil for a valid http URL' do
      expect(UrlValidator.validate('http://example.com')).to be_nil
    end

    it 'returns nil for a valid https URL' do
      expect(UrlValidator.validate('https://example.com/path?q=1')).to be_nil
    end

    it 'returns error for nil URL' do
      expect(UrlValidator.validate(nil)).to eq('URL is required')
    end

    it 'returns error for empty string' do
      expect(UrlValidator.validate('')).to eq('URL is required')
    end

    it 'returns error for whitespace-only string' do
      expect(UrlValidator.validate('   ')).to eq('URL is required')
    end

    it 'returns error for non-http scheme' do
      expect(UrlValidator.validate('ftp://example.com')).to include('Invalid URL')
    end

    it 'returns error for javascript scheme' do
      expect(UrlValidator.validate('javascript:alert(1)')).to include('Invalid URL')
    end

    it 'returns error for data URI' do
      expect(UrlValidator.validate('data:text/html,<h1>hi</h1>')).to include('Invalid URL')
    end

    it 'returns error for URL without host' do
      expect(UrlValidator.validate('http://')).to include('Invalid URL')
    end

    it 'returns error for URL exceeding max length' do
      long_url = "https://example.com/#{'a' * 2049}"
      expect(UrlValidator.validate(long_url)).to include('2048')
    end

    it 'accepts URL at exactly max length' do
      url = "https://example.com/#{'a' * (2048 - 'https://example.com/'.length)}"
      expect(UrlValidator.validate(url)).to be_nil
    end
  end
end
