# frozen_string_literal: true

require "rails_helper"

# Test workflow classes
class EtlWorkflow < Orchestr8::Workflow
  step :fetch, job: FetchDataJob
  step :transform, job: TransformJob, after: :fetch
  step :load, job: LoadJob, after: :transform
end

class ParallelWorkflow < Orchestr8::Workflow
  step :fetch, job: FetchDataJob
  step :transform, job: TransformJob
  step :load, job: LoadJob, after: %i[fetch transform]
end

class FailureTolerantWorkflow < Orchestr8::Workflow
  step :fetch, job: FetchDataJob, on_failure: :continue
  step :transform, job: TransformJob, after: :fetch
  step :notify, job: NotifyJob
end

RSpec.describe "Workflow Lifecycle", type: :integration do
  include ActiveJob::TestHelper

  describe "Workflow.create!" do
    it "creates workflow and step records" do
      workflow = EtlWorkflow.create!(arguments: { "url" => "https://example.com" })

      expect(workflow).to be_persisted
      expect(workflow.steps.count).to eq(3)
      expect(workflow.steps.map(&:name)).to contain_exactly("fetch", "transform", "load")
    end

    it "creates dependency records" do
      workflow = EtlWorkflow.create!(arguments: {})

      steps = workflow.steps_by_name
      expect(steps[:transform].dependencies).to contain_exactly(steps[:fetch])
      expect(steps[:load].dependencies).to contain_exactly(steps[:transform])
      expect(steps[:fetch].dependencies).to be_empty
    end

    it "enqueues steps with no dependencies" do
      workflow = EtlWorkflow.create!(arguments: {})

      steps = workflow.steps_by_name
      expect(steps[:fetch].status).to eq("enqueued")
      expect(steps[:fetch].active_job_id).to be_present
    end

    it "does not enqueue steps with unmet dependencies" do
      workflow = EtlWorkflow.create!(arguments: {})

      steps = workflow.steps_by_name
      expect(steps[:transform].status).to eq("pending")
      expect(steps[:load].status).to eq("pending")
    end

    it "enqueues parallel steps simultaneously" do
      workflow = ParallelWorkflow.create!(arguments: {})

      steps = workflow.steps_by_name
      expect(steps[:fetch].status).to eq("enqueued")
      expect(steps[:transform].status).to eq("enqueued")
      expect(steps[:load].status).to eq("pending")
    end

    it "passes arguments and globals" do
      workflow = EtlWorkflow.create!(
        arguments: { "url" => "https://example.com" },
        globals: { "api_key" => "secret" }
      )

      expect(workflow.arguments).to eq({ "url" => "https://example.com" })
      expect(workflow.globals).to eq({ "api_key" => "secret" })
    end

    it "sets workflow status to running" do
      workflow = EtlWorkflow.create!(arguments: {})

      expect(workflow.status).to eq("running")
      expect(workflow.started_at).to be_present
    end

    it "stores step job_class from definitions" do
      workflow = EtlWorkflow.create!(arguments: {})

      steps = workflow.steps_by_name
      expect(steps[:fetch].job_class).to eq("FetchDataJob")
      expect(steps[:transform].job_class).to eq("TransformJob")
      expect(steps[:load].job_class).to eq("LoadJob")
    end

    it "stores step on_failure mode from definitions" do
      workflow = FailureTolerantWorkflow.create!(arguments: {})

      steps = workflow.steps_by_name
      expect(steps[:fetch].on_failure).to eq("continue")
      expect(steps[:transform].on_failure).to eq("halt")
    end
  end

  describe "Workflow#retry!" do
    it "resets failed steps to pending and re-triggers scheduler" do
      workflow = EtlWorkflow.create!(arguments: {})
      steps = workflow.steps_by_name

      # Simulate: fetch ran and failed
      steps[:fetch].update!(status: "failed", error: "timeout", active_job_id: nil)
      workflow.update!(status: "failed", finished_at: Time.current)

      workflow.retry!

      steps[:fetch].reload
      expect(steps[:fetch].status).to eq("enqueued")
      expect(steps[:fetch].error).to be_nil

      workflow.reload
      expect(workflow.status).to eq("running")
      expect(workflow.finished_at).to be_nil
    end
  end

  describe "Step#retry!" do
    it "resets a single failed step and re-triggers scheduler" do
      workflow = EtlWorkflow.create!(arguments: {})
      steps = workflow.steps_by_name

      # Simulate: fetch ran and failed
      steps[:fetch].update!(status: "failed", error: "timeout", active_job_id: nil)
      workflow.update!(status: "failed", finished_at: Time.current)

      steps[:fetch].retry!

      steps[:fetch].reload
      expect(steps[:fetch].status).to eq("enqueued")
      expect(steps[:fetch].error).to be_nil

      workflow.reload
      expect(workflow.status).to eq("running")
    end
  end
end
