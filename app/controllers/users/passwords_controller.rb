class Users::PasswordsController < Devise::PasswordsController
  rate_limit to: 5, within: 10.minutes, only: :create,
             with: -> { redirect_to new_user_password_path, alert: "Too many attempts. Try again in a few minutes." }

  # Postmark refuses addresses that have bounced. Answer as usual, so that the response
  # doesn't reveal which addresses have accounts.
  rescue_from Postmark::InactiveRecipientError do |error|
    logger.warn "Password reset not delivered: #{error.message}"
    set_flash_message! :notice, :send_paranoid_instructions
    redirect_to new_user_session_path, status: :see_other
  end
end
