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
