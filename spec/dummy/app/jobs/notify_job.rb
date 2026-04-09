# frozen_string_literal: true

class NotifyJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*args); end
end
