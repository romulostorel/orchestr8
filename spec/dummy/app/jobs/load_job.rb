# frozen_string_literal: true

class LoadJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*args); end
end
