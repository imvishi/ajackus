class RecommendEventsJob < ApplicationJob
  prepend RailsEventStore::AsyncHandler

  retry_on Antropic::Error, wait: :polynomially_longer, attempts: 5
  discard_on ActiveRecord::RecordNotFound

  def perform(fact)
    vote = Vote.find_by!(fact.data.slice(:event_id, :user_id))

    Recommendations::Generate.new(vote).call
  end
end
