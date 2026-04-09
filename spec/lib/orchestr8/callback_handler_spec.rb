# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::CallbackHandler do
  let(:workflow) { create(:orchestr8_workflow, status: "running", started_at: Time.current) }

  describe ".on_perform" do
    it "marks step as running" do
      step = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                    status: "enqueued", active_job_id: "job-123")

      described_class.on_perform("job-123")

      step.reload
      expect(step.status).to eq("running")
      expect(step.started_at).to be_present
    end

    it "does nothing for unknown job id" do
      expect { described_class.on_perform("unknown-id") }.not_to raise_error
    end
  end

  describe ".on_success" do
    it "marks step completed and triggers scheduler" do
      fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                     status: "running", active_job_id: "job-123")
      transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
      create(:orchestr8_step_dependency, step: transform, dependency: fetch)

      described_class.on_success("job-123")

      fetch.reload
      expect(fetch.status).to eq("completed")
      expect(fetch.finished_at).to be_present

      # Scheduler should have enqueued the transform step (dependency now met)
      transform.reload
      expect(transform.status).to eq("enqueued")
    end
  end

  describe ".on_failure" do
    it "marks step failed with error info" do
      step = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                    status: "running", active_job_id: "job-456")

      error = RuntimeError.new("something went wrong")
      error.set_backtrace(["line1", "line2"])

      described_class.on_failure("job-456", error)

      step.reload
      expect(step.status).to eq("failed")
      expect(step.error).to include("RuntimeError: something went wrong")
      expect(step.error).to include("line1")
      expect(step.finished_at).to be_present
    end

    it "marks workflow failed when halt step fails" do
      step = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                    status: "running", active_job_id: "job-789", on_failure: "halt")

      error = RuntimeError.new("boom")
      error.set_backtrace([])

      described_class.on_failure("job-789", error)

      workflow.reload
      expect(workflow.status).to eq("failed")
      expect(workflow.finished_at).to be_present
    end

    it "continues workflow when continue step fails" do
      failed_step = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                           status: "running", active_job_id: "job-cont", on_failure: "continue")
      next_step = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
      create(:orchestr8_step_dependency, step: next_step, dependency: failed_step)

      error = RuntimeError.new("non-critical")
      error.set_backtrace([])

      described_class.on_failure("job-cont", error)

      # The downstream step should be enqueued because on_failure is continue
      next_step.reload
      expect(next_step.status).to eq("enqueued")

      workflow.reload
      expect(workflow.status).to eq("running")
    end
  end
end
