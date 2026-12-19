Rails.application.routes.draw do
  resources :routine_exercises
  resources :routines do
    member do
      get :workout, to: "workouts#show"
    end
  end
  resources :exercises
  get "up" => "rails/health#show", as: :rails_health_check
  resource :session, only: %i[new create destroy]
  resources :passwords, param: :token, only: %i[new create edit update]
  resource :setup, only: %i[new create]
  resource :account, only: %i[show update]
  namespace :admin do
    resources :users, except: :show
  end
  root "application#home"

  # Defines the root path route ("/")
  # root "posts#index"
end
