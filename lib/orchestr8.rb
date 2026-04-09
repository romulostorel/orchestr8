# frozen_string_literal: true

require "orchestr8/version"
require "orchestr8/configuration"
require "orchestr8/dsl"
require "orchestr8/stepable"
require "orchestr8/scheduler"
require "orchestr8/callback_handler"
require "orchestr8/engine"

module Orchestr8
  class << self
    attr_accessor :synchronous_mode

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end

    def test_mode!
      self.synchronous_mode = true
    end

    def reset_test_mode!
      self.synchronous_mode = false
    end

    def synchronous?
      synchronous_mode == true
    end
  end
end
