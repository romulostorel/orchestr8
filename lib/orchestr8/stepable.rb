# frozen_string_literal: true

module Orchestr8
  module Stepable
    extend ActiveSupport::Concern

    included do
      attr_accessor :orchestr8_step

      before_perform :orchestr8_on_perform
      after_perform :orchestr8_on_success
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

    private

    def orchestr8_on_perform
      self.orchestr8_step ||= Orchestr8::Step.find_by(active_job_id: job_id)

      return if Orchestr8.synchronous?

      CallbackHandler.on_perform(job_id)
    end

    def orchestr8_on_success
      return if Orchestr8.synchronous?

      CallbackHandler.on_success(job_id)
    end
  end
end
