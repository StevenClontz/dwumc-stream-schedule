namespace :admin do
  desc "Create or promote an admin and print a link to set their password"
  task :create, [ :email, :name ] => :environment do |_task, args|
    abort 'Usage: bin/rails "admin:create[you@example.org,Your Name]"' if args.email.blank?

    begin
      user = User.create_admin!(email: args.email, name: args.name)
    rescue ActiveRecord::RecordInvalid => error
      abort error.message
    end

    url = Rails.application.routes.url_helpers.edit_user_password_url(
      reset_password_token: user.generate_password_token!,
      **Rails.application.config.action_mailer.default_url_options
    )
    puts "#{user.name} <#{user.email}> is an admin."
    puts "Set a password here before #{user.password_link_expires_at.to_fs(:long)}:"
    puts url
  end
end
