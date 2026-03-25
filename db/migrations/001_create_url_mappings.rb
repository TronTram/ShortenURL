# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:url_mappings) do
      primary_key :id
      String :short_code, size: 10, null: false
      Text :original_url, null: false
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP

      index :short_code, unique: true
      index :original_url, unique: true
    end
  end
end
