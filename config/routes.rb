# frozen_string_literal: true

Orchestr8::Engine.routes.draw do
  resources :workflows, only: [:index, :show] do
    member do
      post :retry
    end

    resources :steps, only: [] do
      member do
        post :retry
      end
    end
  end

  root to: "workflows#index"
end
