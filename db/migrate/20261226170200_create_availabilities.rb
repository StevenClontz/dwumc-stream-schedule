class CreateAvailabilities < ActiveRecord::Migration[8.1]
  def change
    create_table :availabilities do |t|
      t.references :user, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :event, null: false, foreign_key: { on_delete: :cascade }
      t.string :status, null: false

      t.timestamps

      t.check_constraint "status IN ('yes', 'maybe', 'no')", name: "availabilities_status_check"
    end

    add_index :availabilities, [ :user_id, :event_id ], unique: true
  end
end
