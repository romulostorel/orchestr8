# frozen_string_literal: true

module Orchestr8
  class Workflow < ActiveRecord::Base
    self.table_name = "orchestr8_workflows"
    include Orchestr8::Dsl

    STATUSES = %w[pending running completed completed_with_warnings failed].freeze

    has_many :steps,
             class_name: "Orchestr8::Step",
             foreign_key: :workflow_id,
             dependent: :destroy,
             inverse_of: :workflow

    validates :status, inclusion: { in: STATUSES }

    STATUSES.each do |status_name|
      define_method(:"#{status_name}?") { status == status_name }
    end

    scope :by_status, ->(status) { where(status: status) }
    scope :by_type, ->(type) { where(type: type) }

    def self.create!(arguments: {}, globals: {}, **attrs)
      workflow = new(type: name, arguments: arguments, globals: globals, **attrs)
      workflow.save!
      create_steps_from_definitions!(workflow)
      create_dependencies_from_definitions!(workflow)
      Scheduler.call(workflow)
      workflow.reload
    end

    def steps_by_name
      steps.index_by { |s| s.name.to_sym }
    end

    def retry!
      transaction do
        steps.where(status: "failed").find_each do |step|
          step.update!(status: "pending", error: nil, started_at: nil, finished_at: nil, active_job_id: nil)
        end
        update!(status: "running", finished_at: nil) if failed? || completed_with_warnings?
      end
      Scheduler.call(self)
    end

    class << self
      private

      def create_steps_from_definitions!(workflow)
        step_definitions.each do |step_name, definition|
          workflow.steps.create!(
            name: step_name.to_s,
            job_class: definition[:job].to_s,
            on_failure: definition[:on_failure].to_s,
            queue: definition[:queue]
          )
        end
      end

      def create_dependencies_from_definitions!(workflow)
        steps_map = workflow.steps_by_name

        step_definitions.each do |step_name, definition|
          definition[:after].each do |dep_name|
            StepDependency.create!(
              step: steps_map[step_name],
              dependency: steps_map[dep_name]
            )
          end
        end
      end
    end
  end
end
