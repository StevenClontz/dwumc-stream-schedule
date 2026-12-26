class CreateAssignments < ActiveRecord::Migration[8.1]
  def change
    create_table :assignments do |t|
      t.references :user, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :event, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end

    add_index :assignments, [ :user_id, :event_id ], unique: true
  end
end
