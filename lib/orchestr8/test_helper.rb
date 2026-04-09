# frozen_string_literal: true

module Orchestr8
  module TestHelper
    def self.included(base)
      base.before { Orchestr8.test_mode! }
      base.after { Orchestr8.reset_test_mode! }
    end
  end
end
