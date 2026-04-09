# frozen_string_literal: true

module Orchestr8
  class Workflow < ActiveRecord::Base
    self.table_name = "orchestr8_workflows"
    include Orchestr8::Dsl

    STATUSES = %w[pending running completed failed].freeze

    has_many :steps,
             class_name: "Orchestr8::Step",
             foreign_key: :workflow_id,
             dependent: :destroy,
             inverse_of: :workflow

    validates :status, inclusion: { in: STATUSES }

    STATUSES.each do |status_name|
      define_method(:"#{status_name}?") { status == status_name }
    end

    scope :by_status, ->(status) { where(status: status) }
    scope :by_type, ->(type) { where(type: type) }

    def steps_by_name
      steps.index_by { |s| s.name.to_sym }
    end
  end
end
