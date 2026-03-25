# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Encoder do
  describe '.encode' do
    it 'returns a 6-character string' do
      code = Encoder.encode('https://example.com')
      expect(code.length).to eq(6)
    end

    it 'returns only alphanumeric characters' do
      code = Encoder.encode('https://example.com')
      expect(code).to match(/\A[A-Za-z0-9]+\z/)
    end

    it 'is deterministic — same URL produces same code' do
      code1 = Encoder.encode('https://example.com')
      code2 = Encoder.encode('https://example.com')
      expect(code1).to eq(code2)
    end

    it 'produces different codes for different URLs' do
      code1 = Encoder.encode('https://example.com')
      code2 = Encoder.encode('https://other.com')
      expect(code1).not_to eq(code2)
    end
  end

  describe '.encode_with_salt' do
    it 'returns a different code than the unsalted version' do
      original = Encoder.encode('https://example.com')
      salted = Encoder.encode_with_salt('https://example.com')
      expect(salted).not_to eq(original)
    end

    it 'returns a 6-character alphanumeric string' do
      code = Encoder.encode_with_salt('https://example.com')
      expect(code.length).to eq(6)
      expect(code).to match(/\A[A-Za-z0-9]+\z/)
    end
  end
end
