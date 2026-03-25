# frozen_string_literal: true

require 'digest'

module Encoder
  BASE62_CHARS = (('0'..'9').to_a + ('A'..'Z').to_a + ('a'..'z').to_a).freeze
  CODE_LENGTH = 6

  def self.encode(url)
    hash = Digest::SHA256.hexdigest(url)
    base62_encode(hash.to_i(16))
  end

  def self.encode_with_salt(url, salt = 1)
    loop do
      hash = Digest::SHA256.hexdigest("#{url}:#{salt}")
      code = base62_encode(hash.to_i(16))
      return code unless code == encode(url)

      salt += 1
    end
  end

  def self.base62_encode(number)
    return BASE62_CHARS[0] * CODE_LENGTH if number.zero?

    result = []
    while number.positive? && result.length < CODE_LENGTH
      result.unshift(BASE62_CHARS[number % 62])
      number /= 62
    end

    result.join.ljust(CODE_LENGTH, BASE62_CHARS[0])
  end
end
