# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::Stepable do
  let(:workflow) { create(:orchestr8_workflow) }
  let(:step) { create(:orchestr8_step, workflow: workflow, name: "fetch", job_class: "FetchDataJob") }

  describe "#output" do
    context "when orchestr8_step is set (inside a workflow)" do
      it "stores data on the step record" do
        job = FetchDataJob.new
        job.orchestr8_step = step

        job.output({ result: "some data" })

        step.reload
        expect(step.output).to eq({ "result" => "some data" })
      end
    end

    context "when orchestr8_step is nil (outside a workflow)" do
      it "is a no-op and does not raise" do
        job = FetchDataJob.new
        job.orchestr8_step = nil

        expect { job.output({ result: "some data" }) }.not_to raise_error
      end
    end
  end

  describe "#payloads" do
    context "when orchestr8_step is nil (outside a workflow)" do
      it "returns an empty hash" do
        job = FetchDataJob.new
        job.orchestr8_step = nil

        expect(job.payloads).to eq({})
      end
    end

    context "when orchestr8_step is set" do
      it "returns upstream outputs keyed by step name" do
        dep_step = create(:orchestr8_step, workflow: workflow, name: "upstream", output: { "value" => 42 })
        create(:orchestr8_step_dependency, step: step, dependency: dep_step)

        job = FetchDataJob.new
        job.orchestr8_step = step

        expect(job.payloads).to eq({ upstream: { "value" => 42 } })
      end

      it "returns nil for failed dependency with on_failure :continue" do
        failed_dep = create(:orchestr8_step, workflow: workflow, name: "failed_step",
                                             status: "failed", on_failure: "continue", output: nil)
        create(:orchestr8_step_dependency, step: step, dependency: failed_dep)

        job = FetchDataJob.new
        job.orchestr8_step = step

        expect(job.payloads).to eq({ failed_step: nil })
      end

      it "returns outputs from multiple dependencies" do
        dep1 = create(:orchestr8_step, workflow: workflow, name: "dep_one", output: { "x" => 1 })
        dep2 = create(:orchestr8_step, workflow: workflow, name: "dep_two", output: { "y" => 2 })
        create(:orchestr8_step_dependency, step: step, dependency: dep1)
        create(:orchestr8_step_dependency, step: step, dependency: dep2)

        job = FetchDataJob.new
        job.orchestr8_step = step

        expect(job.payloads).to eq({ dep_one: { "x" => 1 }, dep_two: { "y" => 2 } })
      end
    end
  end
end
