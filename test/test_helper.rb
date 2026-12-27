ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "mail/network/delivery_methods/test_mailer" # with_failing_email patches it, and Mail loads it lazily

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Makes every email fail as if Postmark had returned the given error.
    def with_failing_email(error = Postmark::Error.new("down"))
      delivery = Mail::TestMailer.instance_method(:deliver!)
      Mail::TestMailer.define_method(:deliver!) { |_mail| raise error }
      yield
    ensure
      Mail::TestMailer.define_method(:deliver!, delivery)
    end
  end
end

class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
end
