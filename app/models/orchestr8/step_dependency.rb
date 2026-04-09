# frozen_string_literal: true

module Orchestr8
  class StepDependency < ActiveRecord::Base
    self.table_name = "orchestr8_step_dependencies"

    belongs_to :step, class_name: "Orchestr8::Step"
    belongs_to :dependency, class_name: "Orchestr8::Step"

    validates :dependency_id, uniqueness: { scope: :step_id }
  end
end
