class Event < ApplicationRecord
  has_many :votes, dependent: :destroy
  has_many :recommendations, foreign_key: :source_event_id, dependent: :delete_all, inverse_of: :source_event

  scope :upcoming, -> { where(starts_at: Time.current..) }

  validates :billetto_id, :title, :starts_at, presence: true
end
