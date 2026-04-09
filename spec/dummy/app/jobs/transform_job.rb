# frozen_string_literal: true

class TransformJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*args); end
end
