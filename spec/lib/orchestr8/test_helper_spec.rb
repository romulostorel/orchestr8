# frozen_string_literal: true

require "rails_helper"
require "orchestr8/test_helper"

EtlWorkflow = Class.new(Orchestr8::Workflow) do
  step :fetch, job: FetchDataJob
  step :transform, job: TransformJob, after: :fetch
  step :load, job: LoadJob, after: :transform
end unless defined?(EtlWorkflow)

RSpec.describe Orchestr8::TestHelper do
  around do |example|
    Orchestr8.test_mode!
    example.run
  ensure
    Orchestr8.reset_test_mode!
  end

  it "executes workflows synchronously" do
    workflow = EtlWorkflow.create!

    expect(workflow.reload.status).to eq("completed")
    expect(workflow.steps.all? { |s| s.status == "completed" }).to be true
  end

  it "sets started_at on the workflow" do
    workflow = EtlWorkflow.create!

    workflow.reload
    expect(workflow.started_at).to be_present
    expect(workflow.finished_at).to be_present
    expect(workflow.finished_at).to be >= workflow.started_at
  end
end
