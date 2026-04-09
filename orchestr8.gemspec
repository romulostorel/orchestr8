# frozen_string_literal: true

require_relative "lib/orchestr8/version"

Gem::Specification.new do |spec|
  spec.name = "orchestr8"
  spec.version = Orchestr8::VERSION
  spec.authors = ["Romulo Storel"]
  spec.email = ["romulostorel.dev@gmail.com"]

  spec.summary = "DAG-based job workflow orchestration for Rails"
  spec.description = "Define multi-step job workflows as directed acyclic graphs. " \
                     "Parallel execution, failure handling, data passing between steps, " \
                     "and a built-in DAG visualizer. No Redis — all state in your database."
  spec.homepage = "https://github.com/romulostorel/orchestr8"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir["{app,config,db,lib}/**/*", "LICENSE", "Rakefile", "README.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "rails", ">= 7.1"
  spec.add_dependency "turbo-rails", ">= 1.5"
end
