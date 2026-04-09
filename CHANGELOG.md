# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-04-09

### Added

- Workflow DSL with `step` macro for defining job DAGs
- Parallel execution of independent steps (no `after:` dependency)
- Sequential execution via explicit `after:` dependencies
- Configurable failure handling per step (`on_failure: :halt` or `:continue`)
- Inter-step data passing with `output()` and `payloads`
- `Orchestr8::Stepable` mixin for ActiveJob classes
- Scheduler with pessimistic locking for concurrency safety
- `Workflow.create!` with automatic step materialization from DSL
- `workflow.retry!` and `step.retry!` for failed step recovery
- Mountable Rails engine with web dashboard
- Workflow list view with status filtering and progress bars
- DAG visualization with color-coded step statuses
- Turbo Stream live updates on step status changes
- Configurable base controller for authentication (`base_controller_class`)
- `Orchestr8::TestHelper` for synchronous workflow execution in tests
- Install generator for database migrations
- GitHub Actions CI for Ruby 3.2, 3.3, and 3.4
