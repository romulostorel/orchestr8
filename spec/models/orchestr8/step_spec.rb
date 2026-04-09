# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::Step, type: :model do
  describe "validations" do
    it "requires name" do
      step = build(:orchestr8_step, name: nil)
      expect(step).not_to be_valid
    end

    it "requires job_class" do
      step = build(:orchestr8_step, job_class: nil)
      expect(step).not_to be_valid
    end

    it "requires status to be a valid value" do
      step = build(:orchestr8_step, status: "bogus")
      expect(step).not_to be_valid
    end

    it "requires on_failure to be halt or continue" do
      step = build(:orchestr8_step, on_failure: "explode")
      expect(step).not_to be_valid
    end

    it "enforces unique name per workflow" do
      workflow = create(:orchestr8_workflow)
      create(:orchestr8_step, workflow: workflow, name: "fetch")
      duplicate = build(:orchestr8_step, workflow: workflow, name: "fetch")
      expect(duplicate).not_to be_valid
    end

    it "defaults status to pending" do
      step = build(:orchestr8_step)
      expect(step.status).to eq("pending")
    end

    it "defaults on_failure to halt" do
      step = build(:orchestr8_step)
      expect(step.on_failure).to eq("halt")
    end
  end

  describe "associations" do
    it "belongs to workflow" do
      expect(described_class.reflect_on_association(:workflow).macro).to eq(:belongs_to)
    end
  end

  describe "status predicates" do
    %w[pending enqueued running completed failed].each do |status_name|
      it "##{status_name}? returns true when status is #{status_name}" do
        step = build(:orchestr8_step, status: status_name)
        expect(step.send(:"#{status_name}?")).to be true
      end
    end
  end

  describe "#dependencies" do
    it "returns steps this step depends on" do
      workflow = create(:orchestr8_workflow)
      step_a = create(:orchestr8_step, workflow: workflow, name: "a")
      step_b = create(:orchestr8_step, workflow: workflow, name: "b")
      create(:orchestr8_step_dependency, step: step_b, dependency: step_a)

      expect(step_b.dependencies).to contain_exactly(step_a)
    end
  end

  describe "#dependents" do
    it "returns steps that depend on this step" do
      workflow = create(:orchestr8_workflow)
      step_a = create(:orchestr8_step, workflow: workflow, name: "a")
      step_b = create(:orchestr8_step, workflow: workflow, name: "b")
      create(:orchestr8_step_dependency, step: step_b, dependency: step_a)

      expect(step_a.dependents).to contain_exactly(step_b)
    end
  end

  describe "#ready?" do
    it "returns true when pending and all dependencies are completed" do
      workflow = create(:orchestr8_workflow)
      dep = create(:orchestr8_step, workflow: workflow, name: "dep", status: "completed")
      step = create(:orchestr8_step, workflow: workflow, name: "main")
      create(:orchestr8_step_dependency, step: step, dependency: dep)

      expect(step).to be_ready
    end

    it "returns false when a dependency is not completed" do
      workflow = create(:orchestr8_workflow)
      dep = create(:orchestr8_step, workflow: workflow, name: "dep", status: "running")
      step = create(:orchestr8_step, workflow: workflow, name: "main")
      create(:orchestr8_step_dependency, step: step, dependency: dep)

      expect(step).not_to be_ready
    end

    it "returns false when step is not pending" do
      workflow = create(:orchestr8_workflow)
      step = create(:orchestr8_step, workflow: workflow, name: "main", status: "enqueued")

      expect(step).not_to be_ready
    end

    it "treats failed dependency with on_failure :continue as satisfied" do
      workflow = create(:orchestr8_workflow)
      dep = create(:orchestr8_step, workflow: workflow, name: "dep",
                   status: "failed", on_failure: "continue")
      step = create(:orchestr8_step, workflow: workflow, name: "main")
      create(:orchestr8_step_dependency, step: step, dependency: dep)

      expect(step).to be_ready
    end
  end

  describe "#halt_on_failure?" do
    it "returns true when on_failure is halt" do
      step = build(:orchestr8_step, on_failure: "halt")
      expect(step).to be_halt_on_failure
    end

    it "returns false when on_failure is continue" do
      step = build(:orchestr8_step, on_failure: "continue")
      expect(step).not_to be_halt_on_failure
    end
  end
end
