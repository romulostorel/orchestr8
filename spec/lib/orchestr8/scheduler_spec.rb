# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::Scheduler do
  let(:workflow) { create(:orchestr8_workflow, arguments: { "url" => "https://example.com" }) }

  describe ".call" do
    context "when steps have no dependencies" do
      it "enqueues steps with no dependencies" do
        step = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob")

        described_class.call(workflow)

        step.reload
        expect(step.status).to eq("enqueued")
      end

      it "marks workflow as running" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob")

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("running")
        expect(workflow.started_at).to be_present
      end

      it "stores active_job_id on the step" do
        step = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob")

        described_class.call(workflow)

        step.reload
        expect(step.active_job_id).to be_present
      end

      it "passes workflow arguments to the job" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob")

        described_class.call(workflow)

        enqueued_jobs = ActiveJob::Base.queue_adapter.enqueued_jobs
        expect(enqueued_jobs.size).to eq(1)
        expect(enqueued_jobs.first["arguments"].first).to include("url" => "https://example.com")
      end

      it "uses step queue override when specified" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob", queue: "critical")

        described_class.call(workflow)

        enqueued_jobs = ActiveJob::Base.queue_adapter.enqueued_jobs
        expect(enqueued_jobs.first["queue_name"]).to eq("critical")
      end

      it "enqueues multiple parallel steps at once" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob")
        create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")

        described_class.call(workflow)

        enqueued_jobs = ActiveJob::Base.queue_adapter.enqueued_jobs
        expect(enqueued_jobs.size).to eq(2)
      end
    end

    context "when steps have unmet dependencies" do
      it "does NOT enqueue steps with unmet dependencies" do
        fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob")
        transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
        create(:orchestr8_step_dependency, step: transform, dependency: fetch)

        described_class.call(workflow)

        transform.reload
        expect(transform.status).to eq("pending")
      end
    end

    context "when dependencies are completed" do
      it "enqueues steps whose dependencies are all completed" do
        fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob", status: "completed")
        transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
        create(:orchestr8_step_dependency, step: transform, dependency: fetch)

        described_class.call(workflow)

        transform.reload
        expect(transform.status).to eq("enqueued")
      end
    end

    context "workflow completion" do
      it "marks workflow as completed when all steps completed" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob", status: "completed")
        create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob", status: "completed")

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("completed")
        expect(workflow.finished_at).to be_present
      end
    end

    context "workflow failure" do
      it "marks workflow as failed when halted step fails and nothing else can run" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
               status: "failed", on_failure: "halt")

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("failed")
        expect(workflow.finished_at).to be_present
      end

      it "continues independent branches when a halt step fails" do
        # Two independent branches: fetch -> transform, notify (independent)
        fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                       status: "failed", on_failure: "halt")
        transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
        create(:orchestr8_step_dependency, step: transform, dependency: fetch)
        notify = create(:orchestr8_step, workflow: workflow, name: "notify", job_class: "NotifyJob")

        described_class.call(workflow)

        # notify has no deps, so it should be enqueued
        notify.reload
        expect(notify.status).to eq("enqueued")
        # transform depends on failed halt step, stays pending (not ready)
        transform.reload
        expect(transform.status).to eq("pending")
      end

      it "marks workflow as failed when halt step fails with blocked pending dependents" do
        fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                       status: "failed", on_failure: "halt")
        transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
        create(:orchestr8_step_dependency, step: transform, dependency: fetch)

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("failed")
        expect(workflow.finished_at).to be_present
      end

      it "enqueues downstream of continue-on-failure step" do
        fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                       status: "failed", on_failure: "continue")
        transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
        create(:orchestr8_step_dependency, step: transform, dependency: fetch)

        described_class.call(workflow)

        transform.reload
        expect(transform.status).to eq("enqueued")
      end
    end

    context "completed_with_warnings" do
      it "marks workflow as completed_with_warnings when only continue-on-failure steps failed" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
               status: "failed", on_failure: "continue")
        create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob",
               status: "completed")

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("completed_with_warnings")
        expect(workflow.finished_at).to be_present
      end

      it "still marks workflow as failed when a halt step fails alongside a continue step" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
               status: "failed", on_failure: "continue")
        create(:orchestr8_step, workflow: workflow, name: "critical", job_class: "LoadJob",
               status: "failed", on_failure: "halt")

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("failed")
      end

      it "does not mark as completed_with_warnings until downstream steps finish" do
        fetch = create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
                       status: "failed", on_failure: "continue")
        transform = create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob")
        create(:orchestr8_step_dependency, step: transform, dependency: fetch)

        described_class.call(workflow)

        # transform is now enqueued; workflow is not finished yet
        workflow.reload
        expect(workflow.status).to eq("running")
        expect(workflow.finished_at).to be_nil
      end

      it "prefers completed over completed_with_warnings when no failures" do
        create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob",
               status: "completed", on_failure: "continue")
        create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob",
               status: "completed")

        described_class.call(workflow)

        workflow.reload
        expect(workflow.status).to eq("completed")
      end
    end
  end
end
