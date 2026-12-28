Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  devise_for :users, controllers: { sessions: "users/sessions", passwords: "users/passwords" }

  root "home#show"
  get "myschedule", to: "home#my_schedule"

  resource :account, only: [ :edit, :update ]

  resources :events

  get "scheduler", to: "schedulers#show"

  resources :users, path: "volunteers" do
    resource :invitation, only: :create
    resource :password_link, only: :create
    resource :admin_access, only: [ :create, :destroy ]
    resource :calendar_token, only: :update

    resources :events, only: [] do
      resource :availability, only: :update
      resource :assignment, only: [ :create, :destroy ]
    end
  end

  get "calendar/:token.ics", to: "calendars#show", as: :calendar, format: false
end
