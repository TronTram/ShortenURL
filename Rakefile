# frozen_string_literal: true

require 'sequel'

namespace :db do
  def db_url(env = nil)
    ENV.fetch('DATABASE_URL') do
      env ||= ENV.fetch('RACK_ENV', 'development')
      "postgres://localhost/shortlink_#{env}"
    end
  end

  desc 'Run database migrations'
  task :migrate do
    Sequel.extension :migration
    db = Sequel.connect(db_url)
    Sequel::Migrator.run(db, 'db/migrations')
    puts "Migrated #{ENV.fetch('RACK_ENV', 'development')} database"
  end

  desc 'Rollback last migration'
  task :rollback do
    Sequel.extension :migration
    db = Sequel.connect(db_url)
    Sequel::Migrator.run(db, 'db/migrations', target: 0)
    puts "Rolled back #{ENV.fetch('RACK_ENV', 'development')} database"
  end

  desc 'Migrate test database'
  task :migrate_test do
    Sequel.extension :migration
    db = Sequel.connect(db_url('test'))
    Sequel::Migrator.run(db, 'db/migrations')
    puts 'Migrated test database'
  end
end
