# frozen_string_literal: true

require "rails_helper"

# Test workflow classes (also defined in integration/workflow_lifecycle_spec.rb)
unless defined?(EtlWorkflow)
  class EtlWorkflow < Orchestr8::Workflow
    step :fetch, job: FetchDataJob
    step :transform, job: TransformJob, after: :fetch
    step :load, job: LoadJob, after: :transform
  end
end

RSpec.describe "Workflow list", type: :request do
  describe "GET /orchestr8" do
    it "renders the workflow list" do
      workflow = EtlWorkflow.create!
      get orchestr8.workflows_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("EtlWorkflow")
    end

    it "shows workflow status" do
      EtlWorkflow.create!
      get orchestr8.workflows_path
      expect(response.body).to include("running")
    end

    it "shows step progress" do
      EtlWorkflow.create!
      get orchestr8.workflows_path
      expect(response.body).to include("1/3")
    end

    it "filters by status" do
      EtlWorkflow.create!
      get orchestr8.workflows_path, params: { status: "completed" }
      expect(response.body).not_to include("EtlWorkflow")
    end
  end
end
