Rails.application.routes.draw do
  root to: "api/v1/health#show"
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"

      # Authentication & Invitations
      post "auth/login", to: "auth#login"
      delete "auth/logout", to: "auth#logout"
      get "auth/me", to: "auth#me"
      post "auth/password/forgot", to: "auth#password_forgot"
      post "auth/password/reset", to: "auth#password_reset"
      post "invitations/accept", to: "invitations#accept"

      # Super Admin
      namespace :admin do
        get "dashboard", to: "dashboard#show"
        resources :properties, only: %i[index create update] do
          post "admins", on: :member, to: "properties#assign_admin"
          delete "admins/:user_id", on: :member, to: "properties#remove_admin"
        end
        resources :property_admins, path: "property-admins", only: %i[index create update]
        resources :users, only: %i[index update]
        resources :audit_logs, path: "audit-logs", only: %i[index]
        get "settings", to: "settings#index"
        put "settings", to: "settings#upsert"
      end

      # Dashboards & Reports
      get "dashboard", to: "dashboards#show"
      get "reports", to: "reports#show"

      # Properties, Buildings, Units
      resources :properties, only: %i[index show create update] do
        resources :buildings, only: %i[index create]
        resources :units, only: %i[index create]
      end
      resources :buildings, only: %i[index create update]
      resources :units, only: %i[index create update] do
        resources :occupancies, only: %i[index create]
      end

      # Occupancies
      resources :occupancies, only: %i[index show] do
        member do
          post :close
          post :transfer
        end
      end

      # Household & Family Members
      get "household", to: "household#show"
      patch "household/profile", to: "household#update_profile"
      get "household/family-members", to: "family_members#index"
      post "household/family-members", to: "family_members#create"
      resources :family_members, path: "family-members", only: %i[index create update]

      # Dynamic Documents
      resources :document_requirements, path: "document-requirements", only: %i[index create update] do
        post :deactivate, on: :member
      end
      resources :document_requests, path: "document-requests", only: %i[index show] do
        member do
          post :submit, to: "document_requests#submit"
          post :submissions, to: "document_requests#submit"
          post :waive
        end
      end
      resources :document_submissions, path: "document-submissions", only: %i[show] do
        member do
          get :download
          post :approve
          post :reject
          post :request_resubmission, path: "request-resubmission"
        end
      end

      # Policies
      resources :policies, only: %i[index show create update] do
        member do
          post :publish
          post :archive
          get :versions
          post :acknowledgements, to: "policies#acknowledge"
        end
      end

      # Billing & Payments
      resources :billings, only: %i[index show create] do
        member do
          post :issue
          post :adjust
          post :void
        end
      end
      resources :payment_methods, path: "payment-methods", only: %i[index create update] do
        get :qr_code, path: "qr-code", on: :member
      end
      resources :payments, only: %i[index show create] do
        member do
          post :verify
          post :reject
          get :evidence
        end
      end

      # Notifications
      resources :notifications, only: %i[index] do
        post :mark_read, path: "mark-read", on: :member
        post :mark_all_read, path: "mark-all-read", on: :collection
        get :preferences, on: :collection
        put :preferences, on: :collection, to: "notifications#update_preference"
      end

      # Optional Isolated AI Assistant
      get "ai/status", to: "ai_assistant#status"
      get "ai/faqs", to: "ai_assistant#faqs"
      post "ai/chat", to: "ai_assistant#chat"
    end
  end
end
