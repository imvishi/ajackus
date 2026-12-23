class RecommendationSerializer
  include JSONAPI::Serializer

  attributes :event_id, :reason

  attribute(:title) { |recommendation| recommendation.event.title }
  attribute(:url) { |recommendation| recommendation.event.url }
  attribute(:starts_at) { |recommendation| recommendation.event.starts_at }
end
