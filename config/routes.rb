Rails.application.routes.draw do
  get "/integrity-center", to: "integrity_center#index", as: :integrity_center
  get "/integrity-center/requests/:id", to: "integrity_center#show", as: :integrity_request
  post "/integrity-center/preflight", to: "integrity_center#preflight", as: :integrity_preflight
  post "/integrity-center/onet-import", to: "integrity_center#import_onet", as: :integrity_onet_import
  post "/integrity-center/job-descriptions", to: "integrity_center#create_job_description", as: :create_job_description
  post "/integrity-center/job-descriptions/:id/revise", to: "integrity_center#revise_job_description", as: :revise_job_description
  post "/integrity-center/job-descriptions/:id/approve", to: "integrity_center#approve_job_description", as: :approve_job_description
  post "/integrity-center/requests/:id/approve", to: "integrity_center#approve", as: :approve_integrity_request
  post "/integrity-center/requests/:id/approve-exception", to: "integrity_center#approve_exception", as: :approve_integrity_exception
  post "/integrity-center/requests/:id/reject", to: "integrity_center#reject", as: :reject_integrity_request
  root "integrity_center#index"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
