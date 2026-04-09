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
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
