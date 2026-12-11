Rails.application.routes.draw do
  # Routes for the Exercise set resource:

  # CREATE
  post("/insert_exercise_set", { :controller => "exercise_sets", :action => "create" })

  # READ
  get("/exercise_sets", { :controller => "exercise_sets", :action => "index" })

  get("/exercise_sets/:path_id", { :controller => "exercise_sets", :action => "show" })

  # UPDATE

  post("/modify_exercise_set/:path_id", { :controller => "exercise_sets", :action => "update" })

  # DELETE
  get("/delete_exercise_set/:path_id", { :controller => "exercise_sets", :action => "destroy" })

  #------------------------------

  # Routes for the Workout exercise resource:

  # CREATE
  post("/insert_workout_exercise", { :controller => "workout_exercises", :action => "create" })

  # READ
  get("/workout_exercises", { :controller => "workout_exercises", :action => "index" })

  get("/workout_exercises/:path_id", { :controller => "workout_exercises", :action => "show" })

  # UPDATE

  post("/modify_workout_exercise/:path_id", { :controller => "workout_exercises", :action => "update" })

  # DELETE
  get("/delete_workout_exercise/:path_id", { :controller => "workout_exercises", :action => "destroy" })

  #------------------------------

  # Routes for the Workout resource:

  # CREATE
  post("/insert_workout", { :controller => "workouts", :action => "create" })

  # READ
  get("/workouts", { :controller => "workouts", :action => "index" })

  get("/workouts/:path_id", { :controller => "workouts", :action => "show" })

  # UPDATE

  post("/modify_workout/:path_id", { :controller => "workouts", :action => "update" })

  # DELETE
  get("/delete_workout/:path_id", { :controller => "workouts", :action => "destroy" })

  #------------------------------

  # Routes for the Routine exercise resource:

  # CREATE
  post("/insert_routine_exercise", { :controller => "routine_exercises", :action => "create" })

  # READ
  get("/routine_exercises", { :controller => "routine_exercises", :action => "index" })

  get("/routine_exercises/:path_id", { :controller => "routine_exercises", :action => "show" })

  # UPDATE

  post("/modify_routine_exercise/:path_id", { :controller => "routine_exercises", :action => "update" })

  # DELETE
  get("/delete_routine_exercise/:path_id", { :controller => "routine_exercises", :action => "destroy" })

  #------------------------------

  # Routes for the Routine resource:

  # CREATE
  post("/insert_routine", { :controller => "routines", :action => "create" })

  # READ
  get("/routines", { :controller => "routines", :action => "index" })

  get("/routines/:path_id", { :controller => "routines", :action => "show" })

  # UPDATE

  post("/modify_routine/:path_id", { :controller => "routines", :action => "update" })

  # DELETE
  get("/delete_routine/:path_id", { :controller => "routines", :action => "destroy" })

  #------------------------------

  # Routes for the Exercise resource:

  # CREATE
  post("/insert_exercise", { :controller => "exercises", :action => "create" })

  # READ
  get("/exercises", { :controller => "exercises", :action => "index" })

  get("/exercises/:path_id", { :controller => "exercises", :action => "show" })

  # UPDATE

  post("/modify_exercise/:path_id", { :controller => "exercises", :action => "update" })

  # DELETE
  get("/delete_exercise/:path_id", { :controller => "exercises", :action => "destroy" })

  #------------------------------

  devise_for :users
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Render's health check (healthCheckPath in render.yaml) and the Docker HEALTHCHECK use it.
  get "up" => "rails/health#show", as: :rails_health_check

  # This is a blank app! Pick your first screen, build out the RCAV, and go from there. E.g.:
  # get("/your_first_screen", { :controller => "pages", :action => "first" })
end
