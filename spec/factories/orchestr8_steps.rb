# frozen_string_literal: true

FactoryBot.define do
  factory :orchestr8_step, class: "Orchestr8::Step" do
    workflow factory: :orchestr8_workflow
    sequence(:name) { |n| "step_#{n}" }
    job_class { "FetchDataJob" }
    status { "pending" }
    on_failure { "halt" }
  end

  factory :orchestr8_step_dependency, class: "Orchestr8::StepDependency" do
    association :step, factory: :orchestr8_step
    association :dependency, factory: :orchestr8_step
  end
end
