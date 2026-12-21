# An event suggested to a user because they liked source_event.
class Recommendation < ApplicationRecord
  belongs_to :source_event, class_name: "Event"
  belongs_to :event

  validates :user_id, :reason, presence: true

  # Hides events that have started or that the user has disliked since.
  def self.visible_to(user_id)
    disliked_ids = Vote.down.where(user_id: user_id).select(:event_id)

    where(user_id: user_id, event: Event.upcoming.where.not(id: disliked_ids)).includes(:event).order(:id)
  end
end
