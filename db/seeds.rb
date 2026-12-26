# Sample data for development. Safe to run more than once.
# For a real admin account, use bin/rails "admin:create[email,name]".
return unless Rails.env.local?

[ [ "Alex Rivera", "alex@example.com" ], [ "Jordan Lee", "jordan@example.com" ], [ "Sam Patel", nil ] ].each do |name, email|
  User.find_or_create_by!(name: name) { |user| user.email = email }
end

if Event.none?
  sunday = Date.current.next_occurring(:sunday)
  Event.new(title: "Sunday Worship", start_date: sunday, start_time: "10:30",
            repeat_weekly: true, repeat_until: sunday + 3.weeks).save_with_repeats
  Event.create!(title: "Wednesday Study", start_date: Date.current.next_occurring(:wednesday), start_time: "18:30")
  Event.create!(title: "Equipment check", start_date: sunday - 1.day, all_day: true)
end
