# frozen_string_literal: true

module Orchestr8
  class WorkflowsController < ApplicationController
    helper_method :compute_layers

    def index
      @workflows = Workflow.order(created_at: :desc)
      @workflows = @workflows.by_status(params[:status]) if params[:status].present?
      @workflows = @workflows.by_type(params[:type]) if params[:type].present?
    end

    def show
      @workflow = Workflow.find(params[:id])
      @steps = @workflow.steps.includes(:dependencies, :dependents)
    end

    def retry
      workflow = Workflow.find(params[:id])
      workflow.retry!
      redirect_to workflow_path(workflow), notice: "Retrying failed steps"
    end

    private

    def compute_layers(steps)
      return [] if steps.empty?

      remaining = steps.to_a.dup
      layers = []

      until remaining.empty?
        layer = remaining.select do |step|
          step.dependencies.all? { |dep| layers.flatten.include?(dep) }
        end

        break if layer.empty?

        layers << layer
        remaining -= layer
      end

      layers
    end
  end
end
