class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :name, null: false
      t.string :email # NULL means this person can be scheduled but can't sign in
      t.string :phone
      t.text :notes
      t.boolean :admin, null: false, default: false
      t.string :calendar_token, null: false

      # Devise. A blank encrypted_password means no password has been set yet.
      t.string :encrypted_password, null: false, default: ""
      t.string :reset_password_token
      t.datetime :reset_password_sent_at
      t.datetime :remember_created_at

      t.timestamps
    end

    add_index :users, :email, unique: true
    add_index :users, :calendar_token, unique: true
    add_index :users, :reset_password_token, unique: true
  end
end
