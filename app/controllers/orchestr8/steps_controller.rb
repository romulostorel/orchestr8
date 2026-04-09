# frozen_string_literal: true

module Orchestr8
  class StepsController < ApplicationController
    def retry
      workflow = Workflow.find(params[:workflow_id])
      step = workflow.steps.find(params[:id])
      step.retry!
      redirect_to workflow_path(workflow), notice: "Retrying step: #{step.name}"
    end
  end
end
