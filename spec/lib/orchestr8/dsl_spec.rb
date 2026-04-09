# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::Dsl do
  # Use a fresh anonymous subclass for each example group to avoid cross-test pollution
  let(:workflow_class) do
    Class.new(Orchestr8::Workflow)
  end

  describe ".step" do
    context "registering step definitions" do
      it "registers a single step" do
        workflow_class.step :fetch, job: FetchDataJob

        expect(workflow_class.step_definitions).to have_key(:fetch)
      end

      it "registers multiple steps" do
        workflow_class.step :fetch, job: FetchDataJob
        workflow_class.step :transform, job: TransformJob, after: :fetch

        expect(workflow_class.step_definitions.keys).to contain_exactly(:fetch, :transform)
      end
    end

    context "storing after dependencies" do
      it "stores a symbol dependency as an array" do
        workflow_class.step :fetch, job: FetchDataJob
        workflow_class.step :transform, job: TransformJob, after: :fetch

        expect(workflow_class.step_definitions[:transform][:after]).to eq([:fetch])
      end

      it "stores an array of dependencies as-is" do
        workflow_class.step :fetch, job: FetchDataJob
        workflow_class.step :transform, job: TransformJob
        workflow_class.step :load, job: LoadJob, after: [:fetch, :transform]

        expect(workflow_class.step_definitions[:load][:after]).to eq([:fetch, :transform])
      end

      it "stores empty array when no after is given" do
        workflow_class.step :fetch, job: FetchDataJob

        expect(workflow_class.step_definitions[:fetch][:after]).to eq([])
      end
    end

    context "on_failure option" do
      it "defaults on_failure to :halt" do
        workflow_class.step :fetch, job: FetchDataJob

        expect(workflow_class.step_definitions[:fetch][:on_failure]).to eq(:halt)
      end

      it "allows on_failure :continue" do
        workflow_class.step :fetch, job: FetchDataJob, on_failure: :continue

        expect(workflow_class.step_definitions[:fetch][:on_failure]).to eq(:continue)
      end
    end

    context "queue option" do
      it "stores the queue option" do
        workflow_class.step :fetch, job: FetchDataJob, queue: "critical"

        expect(workflow_class.step_definitions[:fetch][:queue]).to eq("critical")
      end

      it "stores nil queue when not specified" do
        workflow_class.step :fetch, job: FetchDataJob

        expect(workflow_class.step_definitions[:fetch][:queue]).to be_nil
      end
    end

    context "error cases" do
      it "raises DuplicateStepError when the same step name is registered twice" do
        workflow_class.step :fetch, job: FetchDataJob

        expect do
          workflow_class.step :fetch, job: FetchDataJob
        end.to raise_error(Orchestr8::DuplicateStepError, /fetch/)
      end

      it "raises UnknownStepError when after references an undefined step" do
        expect do
          workflow_class.step :transform, job: TransformJob, after: :nonexistent
        end.to raise_error(Orchestr8::UnknownStepError, /nonexistent/)
      end

      it "raises CircularDependencyError when a cycle exists in step definitions" do
        # Build a cycle by directly injecting into step_definitions
        # (the DSL prevents forward references, so we must inject manually)
        workflow_class.step_definitions[:a] = { job: FetchDataJob, after: [:c], on_failure: :halt, queue: nil }
        workflow_class.step_definitions[:b] = { job: TransformJob, after: [:a], on_failure: :halt, queue: nil }
        workflow_class.step_definitions[:c] = { job: LoadJob, after: [:b], on_failure: :halt, queue: nil }

        expect do
          workflow_class.send(:detect_cycles!)
        end.to raise_error(Orchestr8::CircularDependencyError)
      end
    end
  end

  describe "inheritance" do
    it "child class does not share step_definitions with parent" do
      parent_class = Class.new(Orchestr8::Workflow)
      parent_class.step :fetch, job: FetchDataJob

      child_class = Class.new(parent_class)

      # Child inherits a copy of parent's definitions
      expect(child_class.step_definitions).to have_key(:fetch)

      # Adding to child does not affect parent
      child_class.step :transform, job: TransformJob

      expect(parent_class.step_definitions).not_to have_key(:transform)
      expect(child_class.step_definitions).to have_key(:transform)
    end

    it "parent class does not share step_definitions with child" do
      parent_class = Class.new(Orchestr8::Workflow)
      parent_class.step :fetch, job: FetchDataJob

      # Child is created after parent defines :fetch, so it inherits :fetch
      child_class = Class.new(parent_class)
      child_class.step :transform, job: TransformJob

      expect(parent_class.step_definitions.keys).to contain_exactly(:fetch)
      expect(child_class.step_definitions.keys).to contain_exactly(:fetch, :transform)
    end
  end
end
