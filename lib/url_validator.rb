# frozen_string_literal: true

require 'uri'

module UrlValidator
  MAX_LENGTH = 2048

  def self.validate(url)
    return 'URL is required' if url.nil? || url.to_s.strip.empty?
    return "URL must not exceed #{MAX_LENGTH} characters" if url.to_s.length > MAX_LENGTH

    uri = URI.parse(url.to_s.strip)
    unless %w[http https].include?(uri.scheme)
      return 'Invalid URL: must be a valid http or https URL'
    end

    return 'Invalid URL: must be a valid http or https URL' if uri.host.nil? || uri.host.empty?

    nil
  rescue URI::InvalidURIError
    'Invalid URL: must be a valid http or https URL'
  end
end
