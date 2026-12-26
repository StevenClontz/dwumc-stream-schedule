class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.string :title, null: false
      t.datetime :starts_at, null: false # local midnight for all-day events
      t.boolean :all_day, null: false, default: false
      t.text :notes

      t.timestamps
    end

    add_index :events, :starts_at
  end
end
