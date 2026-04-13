# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::Workflow, type: :model do
  describe "validations" do
    it "requires status to be a valid value" do
      workflow = described_class.new(type: "Orchestr8::Workflow", status: "invalid")
      expect(workflow).not_to be_valid
      expect(workflow.errors[:status]).to be_present
    end

    it "defaults status to pending" do
      workflow = described_class.new(type: "Orchestr8::Workflow")
      expect(workflow.status).to eq("pending")
    end
  end

  describe "associations" do
    it "has many steps" do
      expect(described_class.reflect_on_association(:steps).macro).to eq(:has_many)
    end
  end

  describe "status predicates" do
    it "#pending? returns true when status is pending" do
      workflow = build(:orchestr8_workflow, status: "pending")
      expect(workflow).to be_pending
    end

    it "#running? returns true when status is running" do
      workflow = build(:orchestr8_workflow, status: "running")
      expect(workflow).to be_running
    end

    it "#completed? returns true when status is completed" do
      workflow = build(:orchestr8_workflow, status: "completed")
      expect(workflow).to be_completed
    end

    it "#failed? returns true when status is failed" do
      workflow = build(:orchestr8_workflow, status: "failed")
      expect(workflow).to be_failed
    end

    it "#completed_with_warnings? returns true when status is completed_with_warnings" do
      workflow = build(:orchestr8_workflow, status: "completed_with_warnings")
      expect(workflow).to be_completed_with_warnings
    end

    it "accepts completed_with_warnings as a valid status" do
      workflow = described_class.new(type: "Orchestr8::Workflow", status: "completed_with_warnings")
      workflow.valid?
      expect(workflow.errors[:status]).to be_empty
    end
  end

  describe "#retry!" do
    it "resets failed steps and re-runs the workflow for a completed_with_warnings workflow" do
      workflow = create(:orchestr8_workflow, status: "completed_with_warnings", finished_at: Time.current)
      failed_step = create(:orchestr8_step, workflow: workflow, name: "fetch",
                           job_class: "FetchDataJob", status: "failed", on_failure: "continue",
                           error: "boom", finished_at: Time.current)
      create(:orchestr8_step, workflow: workflow, name: "transform", job_class: "TransformJob",
             status: "completed")

      workflow.retry!

      workflow.reload
      failed_step.reload
      expect(workflow.status).not_to eq("completed_with_warnings")
      expect(workflow.finished_at).to be_nil
      # The continue step was reset and then either enqueued or re-failed; should not still be "failed"
      # with the old error.
      expect(failed_step.error).to be_nil
    end
  end

  describe "#steps_by_name" do
    it "returns steps indexed by name" do
      workflow = create(:orchestr8_workflow)
      step_a = create(:orchestr8_step, workflow: workflow, name: "fetch")
      step_b = create(:orchestr8_step, workflow: workflow, name: "transform")

      result = workflow.steps_by_name

      expect(result[:fetch]).to eq(step_a)
      expect(result[:transform]).to eq(step_b)
    end
  end
end
