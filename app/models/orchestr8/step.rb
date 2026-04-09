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
      workflow.update!(status: "running", finished_at: nil) if workflow.failed?
      Scheduler.call(workflow)
    end
  end
end
