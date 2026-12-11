Rails.application.routes.draw do
  devise_for :users

  # Dashboard
  root "dashboard#index"

  # Progress tracking
  get "/progress", to: "progress#index", as: :progress

  # Personal routines
  resources :routines, only: [:index, :show, :create, :update, :destroy] do
    post :add_exercise, on: :member

    resources :routine_exercises, only: [:update, :destroy]
    resources :workouts, only: [:create]
  end

  # AI Routine Builder
  get "/routine-builder",
      to: "routine_builders#new",
      as: :ai_routine_builder

  post "/routine-builder/preview",
       to: "routine_builders#preview",
       as: :ai_routine_preview

  post "/routine-builder/save",
       to: "routine_builders#create",
       as: :ai_routine_save

  # Preset Routine Library
  get "/preset-routines",
      to: "preset_routines#index",
      as: :preset_routines

  post "/preset-routines/:program_key/copy",
       to: "preset_routines#create",
       as: :copy_preset_routine

  # Workout sessions
  resources :workouts, only: [:index, :show] do
    post :finish, on: :member
    delete :cancel, on: :member

    resources :exercise_sets, only: [:update]
  end

  # Application health check
  get "up" => "rails/health#show", as: :rails_health_check
end
