# frozen_string_literal: true

require "rails_helper"

unless defined?(EtlWorkflow)
  class EtlWorkflow < Orchestr8::Workflow
    step :fetch, job: FetchDataJob
    step :transform, job: TransformJob, after: :fetch
    step :load, job: LoadJob, after: :transform
  end
end

RSpec.describe "Workflow detail", type: :request do
  describe "GET /orchestr8/workflows/:id" do
    it "renders the workflow detail page" do
      workflow = EtlWorkflow.create!
      get orchestr8.workflow_path(workflow)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("EtlWorkflow")
    end

    it "shows all step nodes" do
      workflow = EtlWorkflow.create!
      get orchestr8.workflow_path(workflow)
      expect(response.body).to include("fetch")
      expect(response.body).to include("transform")
      expect(response.body).to include("load")
    end

    it "shows step statuses" do
      workflow = EtlWorkflow.create!
      get orchestr8.workflow_path(workflow)
      expect(response.body).to include("enqueued")
      expect(response.body).to include("pending")
    end

    it "shows job class names" do
      workflow = EtlWorkflow.create!
      get orchestr8.workflow_path(workflow)
      expect(response.body).to include("FetchDataJob")
      expect(response.body).to include("TransformJob")
      expect(response.body).to include("LoadJob")
    end

    it "shows retry button for failed workflows" do
      workflow = EtlWorkflow.create!
      workflow.steps.first.update!(status: "failed", error: "something went wrong")
      workflow.update!(status: "failed", finished_at: Time.current)
      get orchestr8.workflow_path(workflow)
      expect(response.body).to include("Retry Workflow")
    end

    it "shows error message for failed steps" do
      workflow = EtlWorkflow.create!
      workflow.steps.find_by(name: "fetch").update!(status: "failed", error: "connection timeout")
      get orchestr8.workflow_path(workflow)
      expect(response.body).to include("connection timeout")
    end
  end

  describe "POST /orchestr8/workflows/:id/retry" do
    it "retries failed steps and redirects to show" do
      workflow = EtlWorkflow.create!
      workflow.steps.first.update!(status: "failed", error: "timeout")
      workflow.update!(status: "failed", finished_at: Time.current)

      post orchestr8.retry_workflow_path(workflow)

      expect(response).to redirect_to(orchestr8.workflow_path(workflow))
      follow_redirect!
      expect(response.body).to include("Retrying failed steps")
    end
  end
end
