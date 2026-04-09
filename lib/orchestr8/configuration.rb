# frozen_string_literal: true

module Orchestr8
  class Configuration
    attr_accessor :base_controller_class

    def initialize
      @base_controller_class = "::ActionController::Base"
    end
  end
end
