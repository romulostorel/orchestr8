# frozen_string_literal: true

Rails.application.routes.draw do
  mount Orchestr8::Engine, at: "/orchestr8"
end
