Rails.application.routes.draw do
  devise_for :users

  root "dashboard#index"

  # Progress tracking
  get "/progress", to: "progress#index", as: :progress

  # Personal strength goals
  resources :strength_goals, only: [:create, :destroy]

  # Personal routines
  resources :routines, only: [:index, :show, :create, :update, :destroy] do
    post :add_exercise, on: :member

    resources :routine_exercises, only: [:update, :destroy]
    resources :workouts, only: [:create]
  end

  # AI routine builder
  get "/routine-builder",
      to: "routine_builders#new",
      as: :ai_routine_builder

  post "/routine-builder/preview",
       to: "routine_builders#preview",
       as: :ai_routine_preview

  post "/routine-builder/save",
       to: "routine_builders#create",
       as: :ai_routine_save

  # Preset training programs
  get "/preset-routines",
      to: "preset_routines#index",
      as: :preset_routines

  post "/preset-routines/:program_key/copy",
       to: "preset_routines#create",
       as: :copy_preset_routine

  # Workout tracking and history
  resources :workouts, only: [:index, :show, :destroy] do
    post :finish, on: :member
    delete :cancel, on: :member

    resources :exercise_sets, only: [:update]
  end

  # Historical workout imports
  resources :workout_imports, only: [:new, :create, :show] do
    post :confirm, on: :member
  end

  # Application health check
  get "up" => "rails/health#show", as: :rails_health_check
end
