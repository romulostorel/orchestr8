# frozen_string_literal: true

FactoryBot.define do
  factory :orchestr8_workflow, class: "Orchestr8::Workflow" do
    type { "Orchestr8::Workflow" }
    status { "pending" }
    arguments { {} }
    globals { {} }
  end
end
