require "test_helper"

class SignInTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "sign in and out" do
    post user_session_path, params: { user: { email: "ALEX@example.com", password: "wrong password" } }
    assert_response :unprocessable_content

    post user_session_path, params: { user: { email: "ALEX@example.com", password: "correct horse" } }
    assert_redirected_to root_path
    delete destroy_user_session_path
    get edit_account_path
    assert_redirected_to new_user_session_path
  end

  test "an invited volunteer sets a password, is signed in, and the link stops working" do
    jordan = users(:jordan)
    sign_in users(:admin)
    assert_emails(1) { post user_invitation_path(jordan) }
    assert_equal [ jordan.email ], ActionMailer::Base.deliveries.last.to
    sign_out :user

    token = emailed_token
    get edit_user_password_path(reset_password_token: token)
    assert_response :success
    set_password(token, "short")
    assert_response :unprocessable_content
    set_password(token, "a new password")
    get root_path
    assert_redirected_to user_path(jordan)

    delete destroy_user_session_path
    set_password(token, "another password")
    assert_response :unprocessable_content
    assert jordan.reload.valid_password?("a new password")
  end

  test "resetting a password by email ends other sessions" do
    other_device = open_session
    other_device.post user_session_path, params: { user: { email: "alex@example.com", password: "correct horse" } }

    assert_emails(1) { post user_password_path, params: { user: { email: "alex@example.com" } } }
    set_password(emailed_token, "a new password")

    other_device.get user_path(users(:alex))
    other_device.assert_redirected_to new_user_session_path
  end

  test "asking for a reset doesn't reveal which emails have accounts" do
    answers = [ "alex@example.com", "nobody@example.com" ].map do |email|
      post user_password_path, params: { user: { email: email } }
      [ response.status, response.location, flash.to_h ]
    end
    with_failing_email(Postmark::InactiveRecipientError.new(406, "{}", { "Message" => "inactive" })) do
      post user_password_path, params: { user: { email: "alex@example.com" } }
      answers << [ response.status, response.location, flash.to_h ]
    end
    assert_equal 1, answers.uniq.size, answers.inspect
  end

  test "changing your own password" do
    alex = users(:alex)
    sign_in alex
    get edit_account_path
    assert_response :success

    [ [ "wrong password", "a new password", "a new password" ],
      [ "correct horse", "a new password", "a mismatch" ],
      [ "correct horse", "", "" ] ].each do |current, password, confirmation|
      change_password(current, password, confirmation)
      assert_response :unprocessable_content
    end
    assert alex.reload.valid_password?("correct horse")

    change_password("correct horse", "a new password", "a new password")
    assert alex.reload.valid_password?("a new password")
    get user_path(alex)
    assert_response :success, "should still be signed in"
  end

  private

  def emailed_token
    ActionMailer::Base.deliveries.last.text_part.body.to_s[/reset_password_token=(\S+)/, 1]
  end

  def set_password(token, password)
    put user_password_path, params: { user: { reset_password_token: token, password: password, password_confirmation: password } }
  end

  def change_password(current, password, confirmation)
    patch account_path, params: { user: { current_password: current, password: password, password_confirmation: confirmation } }
  end
end
