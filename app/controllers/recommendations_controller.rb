class RecommendationsController < ApplicationController
  before_action :require_user!

  # GET /events/:event_id/recommendations   header: Authorization: Bearer <token>
  def index
    recommendations = Event.find(params[:event_id]).recommendations.visible_to(current_user_id)

    render json: RecommendationSerializer.new(recommendations).serializable_hash
  end
end
