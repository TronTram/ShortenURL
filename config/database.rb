# frozen_string_literal: true

require 'sequel'

module Config
  module Database
    def self.connection
      @connection ||= connect
    end

    def self.connect
      url = ENV.fetch('DATABASE_URL') do
        env = ENV.fetch('RACK_ENV', 'development')
        "postgres://localhost/shortlink_#{env}"
      end

      Sequel.connect(url)
    end

    def self.disconnect
      @connection&.disconnect
      @connection = nil
    end
  end
end

DB = Config::Database.connection
