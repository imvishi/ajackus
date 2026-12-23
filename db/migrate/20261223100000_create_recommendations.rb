class CreateRecommendations < ActiveRecord::Migration[8.1]
  def change
    create_table :recommendations do |t|
      t.string :user_id, null: false
      t.references :source_event, null: false, index: false, foreign_key: { to_table: :events, on_delete: :cascade }
      t.references :event, null: false, foreign_key: { on_delete: :cascade }
      t.text :reason, null: false
      t.timestamps

      t.index %i[user_id source_event_id event_id], unique: true
      t.index :source_event_id
    end
  end
end
