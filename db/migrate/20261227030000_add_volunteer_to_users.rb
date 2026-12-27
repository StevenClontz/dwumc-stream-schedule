class AddVolunteerToUsers < ActiveRecord::Migration[8.1]
  def change
    # Everyone so far has been a volunteer.
    add_column :users, :volunteer, :boolean, null: false, default: true
  end
end
