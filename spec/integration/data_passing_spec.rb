# frozen_string_literal: true

require "rails_helper"
require "orchestr8/test_helper"

# Jobs that actually use output/payloads
class ProducerJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*_args)
    output(records: [1, 2, 3], source: "api")
  end
end

class ConsumerJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*_args)
    data = payloads[:produce]
    raise "payloads returned empty" if data.nil?

    output(transformed: data["records"].map { |r| r * 10 })
  end
end

class MultiConsumerJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*_args)
    a_data = payloads[:produce_a]
    b_data = payloads[:produce_b]
    raise "produce_a payload missing" if a_data.nil?
    raise "produce_b payload missing" if b_data.nil?

    output(merged: a_data["value"] + b_data["value"])
  end
end

class ProducerAJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*_args)
    output(value: 10)
  end
end

class ProducerBJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*_args)
    output(value: 20)
  end
end

class DataPipelineWorkflow < Orchestr8::Workflow
  step :produce, job: ProducerJob
  step :consume, job: ConsumerJob, after: :produce
end

class ParallelDataWorkflow < Orchestr8::Workflow
  step :produce_a, job: ProducerAJob
  step :produce_b, job: ProducerBJob
  step :merge, job: MultiConsumerJob, after: [:produce_a, :produce_b]
end

RSpec.describe "Data passing between steps", type: :integration do
  around do |example|
    Orchestr8.test_mode!
    example.run
  ensure
    Orchestr8.reset_test_mode!
  end

  it "passes output from producer to consumer via payloads" do
    workflow = DataPipelineWorkflow.create!

    expect(workflow.reload.status).to eq("completed")

    produce_step = workflow.steps_by_name[:produce]
    expect(produce_step.output).to eq("records" => [1, 2, 3], "source" => "api")

    consume_step = workflow.steps_by_name[:consume]
    expect(consume_step.output).to eq("transformed" => [10, 20, 30])
  end

  it "passes output from parallel producers to a fan-in consumer" do
    workflow = ParallelDataWorkflow.create!

    expect(workflow.reload.status).to eq("completed")

    merge_step = workflow.steps_by_name[:merge]
    expect(merge_step.output).to eq("merged" => 30)
  end
end
