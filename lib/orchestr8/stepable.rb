# frozen_string_literal: true

module Orchestr8
  module Stepable
    extend ActiveSupport::Concern

    included do
      attr_accessor :orchestr8_step
    end

    def output(data)
      return unless orchestr8_step

      orchestr8_step.update!(output: data)
    end

    def payloads
      return {} unless orchestr8_step

      orchestr8_step.dependencies.each_with_object({}) do |dep, hash|
        hash[dep.name.to_sym] = dep.output
      end
    end
  end
end
