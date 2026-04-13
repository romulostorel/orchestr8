# frozen_string_literal: true

module Orchestr8
  class Step < ActiveRecord::Base
    self.table_name = "orchestr8_steps"

    STATUSES = %w[pending enqueued running completed failed].freeze
    FAILURE_MODES = %w[halt continue].freeze

    belongs_to :workflow, class_name: "Orchestr8::Workflow", inverse_of: :steps

    has_many :step_dependencies,
             class_name: "Orchestr8::StepDependency",
             foreign_key: :step_id,
             dependent: :destroy

    has_many :dependencies,
             through: :step_dependencies,
             source: :dependency

    has_many :dependent_links,
             class_name: "Orchestr8::StepDependency",
             foreign_key: :dependency_id,
             dependent: :destroy

    has_many :dependents,
             through: :dependent_links,
             source: :step

    validates :name, presence: true, uniqueness: { scope: :workflow_id }
    validates :job_class, presence: true
    validates :status, inclusion: { in: STATUSES }
    validates :on_failure, inclusion: { in: FAILURE_MODES }

    STATUSES.each do |status_name|
      define_method(:"#{status_name}?") { status == status_name }
    end

    def halt_on_failure?
      on_failure == "halt"
    end

    def ready?
      return false unless pending?

      dependencies.all? { |dep| dep.completed? || (dep.failed? && !dep.halt_on_failure?) }
    end

    def retry!
      update!(status: "pending", error: nil, started_at: nil, finished_at: nil, active_job_id: nil)
      if workflow.failed? || workflow.completed_with_warnings?
        workflow.update!(status: "running", finished_at: nil)
      end
      Scheduler.call(workflow)
    end

    after_update_commit :broadcast_status_change, if: :saved_change_to_status?

    private

    def broadcast_status_change
      Turbo::StreamsChannel.broadcast_replace_to(
        "orchestr8_workflow_#{workflow_id}",
        target: "step-#{id}",
        partial: "orchestr8/workflows/step_node",
        locals: { step: self }
      )
    rescue StandardError
      # Turbo broadcast is best-effort; do not fail if ActionCable is not configured
    end
  end
end
