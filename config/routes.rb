Rails.application.routes.draw do
  resources :routine_exercises, only: %i[create edit update destroy] do
    patch :move, on: :member
  end
  resources :routines do
    resources :workouts, only: :create
    post :copy_day, on: :member
    post :duplicate, on: :member
  end
  resources :workouts, only: %i[index show destroy]
  resources :exercises
  get "up" => "rails/health#show", as: :rails_health_check
  resource :session, only: %i[new create destroy]
  resources :passwords, param: :token, only: %i[new create edit update]
  resource :setup, only: %i[new create]
  resource :account, only: %i[show update]
  resource :reminder, only: :update do
    post :reset
  end
  get "calendar/:token(.:format)" => "calendars#show", as: :calendar, constraints: { token: %r{[^/.]+} }
  namespace :admin do
    resources :users, except: :show
  end
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: "json" }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker, defaults: { format: "js" }
  root "home#show"

  # Defines the root path route ("/")
  # root "posts#index"
end
