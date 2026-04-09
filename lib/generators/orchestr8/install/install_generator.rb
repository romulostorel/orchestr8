# frozen_string_literal: true

module Orchestr8
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("../../../../db/migrate", __dir__)

      def copy_migrations
        rake "orchestr8:install:migrations"
      end
    end
  end
end
