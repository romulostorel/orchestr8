# frozen_string_literal: true

class FetchDataJob < ApplicationJob
  include Orchestr8::Stepable

  def perform(*args); end
end
