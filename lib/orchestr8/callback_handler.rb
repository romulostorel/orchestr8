# frozen_string_literal: true

module Orchestr8
  class CallbackHandler
    def self.on_perform(active_job_id)
      step = find_step(active_job_id)
      return unless step

      step.update!(status: "running", started_at: Time.current)
    end

    def self.on_success(active_job_id)
      step = find_step(active_job_id)
      return unless step

      step.update!(status: "completed", finished_at: Time.current)
      Scheduler.call(step.workflow)
    end

    def self.on_failure(active_job_id, error)
      step = find_step(active_job_id)
      return unless step

      error_message = "#{error.class}: #{error.message}"
      error_message += "\n#{error.backtrace&.first(20)&.join("\n")}" if error.backtrace
      step.update!(status: "failed", error: error_message, finished_at: Time.current)
      Scheduler.call(step.workflow)
    end

    def self.find_step(active_job_id)
      Step.find_by(active_job_id: active_job_id)
    end

    private_class_method :find_step
  end
end
