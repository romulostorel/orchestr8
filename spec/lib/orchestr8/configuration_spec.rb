# frozen_string_literal: true

require "rails_helper"

RSpec.describe Orchestr8::Configuration do
  after { Orchestr8.reset_configuration! }

  describe ".configure" do
    it "yields a configuration object" do
      Orchestr8.configure do |config|
        expect(config).to be_a(described_class)
      end
    end

    it "sets base_controller_class" do
      Orchestr8.configure do |config|
        config.base_controller_class = "AdminController"
      end

      expect(Orchestr8.configuration.base_controller_class).to eq("AdminController")
    end

    it "defaults base_controller_class to ActionController::Base" do
      expect(Orchestr8.configuration.base_controller_class).to eq("::ActionController::Base")
    end
  end
end
