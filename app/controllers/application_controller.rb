class ApplicationController < ActionController::Base
  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :authenticate_user!
  check_authorization unless: :devise_controller?

  rescue_from CanCan::AccessDenied do
    redirect_to root_path, alert: "You don't have access to that."
  end

  rescue_from Postmark::Error do |error|
    logger.error "Email failed: #{error.class}: #{error.message}"
    redirect_back_or_to root_path, alert: "The email couldn't be sent. Please try again later."
  end
end
