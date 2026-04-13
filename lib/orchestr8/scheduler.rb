# frozen_string_literal: true

module Orchestr8
  class Scheduler
    def self.call(workflow)
      new(workflow).call
    end

    def initialize(workflow)
      @workflow = workflow
    end

    def call
      workflow.with_lock do
        if workflow.pending?
          workflow.update!(status: "running", started_at: Time.current)
        end

        loop do
          ready_steps = find_ready_steps
          break if ready_steps.empty?

          enqueue_steps(ready_steps)
          break unless Orchestr8.synchronous?

          workflow.steps.reload
        end

        update_workflow_status
      end
    end

    private

    attr_reader :workflow

    def find_ready_steps
      workflow.steps.includes(:dependencies).select(&:ready?)
    end

    def enqueue_steps(steps)
      steps.each do |step|
        job_class = step.job_class.constantize
        job = job_class.new(workflow.arguments)
        job.orchestr8_step = step if job.respond_to?(:orchestr8_step=)
        job.queue_name = step.queue if step.queue.present?
        step.update!(status: "enqueued", active_job_id: job.job_id)

        if Orchestr8.synchronous?
          step.update!(status: "running", started_at: Time.current)
          begin
            job.perform_now
            step.update!(status: "completed", finished_at: Time.current)
          rescue StandardError => e
            error_msg = "#{e.class}: #{e.message}"
            step.update!(status: "failed", error: error_msg, finished_at: Time.current)
          end
        else
          job.enqueue
        end
      end
    end

    def update_workflow_status
      steps = workflow.steps.reload
      all_statuses = steps.map(&:status)

      if all_statuses.all? { |s| s == "completed" }
        workflow.update!(status: "completed", finished_at: Time.current)
      elsif nothing_can_progress?(steps)
        new_status = all_failures_continuable?(steps) ? "completed_with_warnings" : "failed"
        workflow.update!(status: new_status, finished_at: Time.current)
      end
    end

    def nothing_can_progress?(steps)
      has_failure = steps.any?(&:failed?)
      no_active = steps.none? { |s| s.enqueued? || s.running? }
      no_ready = steps.none?(&:ready?)

      has_failure && no_active && no_ready
    end

    # True when the workflow has failures but every failed step is continue-on-failure.
    # In this case the workflow completed all reachable work despite non-critical failures.
    def all_failures_continuable?(steps)
      failed_steps = steps.select(&:failed?)
      failed_steps.any? && failed_steps.none?(&:halt_on_failure?)
    end
  end
end
