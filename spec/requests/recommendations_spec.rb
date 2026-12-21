require "rails_helper"

RSpec.describe "Recommendations", type: :request do
  let(:liked) { create_event }

  def recommend(event, **attrs)
    Recommendation.create!({ user_id: "user_1", source_event: liked, event: event, reason: "Same DJ" }.merge(attrs))
  end

  it "requires sign-in" do
    get "/events/#{liked.id}/recommendations"

    expect(response).to have_http_status(:unauthorized)
  end

  context "when signed in" do
    before { sign_in_as("user_1") }

    it "returns the saved recommendations with their reasons" do
      event = create_event(title: "Club night")
      recommend(event)

      get "/events/#{liked.id}/recommendations"

      expect(json["data"].sole["attributes"]).to include(
        "event_id" => event.id, "title" => "Club night", "reason" => "Same DJ"
      )
    end

    it "hides other users', started and since-disliked events" do
      disliked = create_event
      recommend(create_event, user_id: "user_2")
      recommend(create_event(starts_at: 1.hour.ago))
      recommend(disliked)
      Vote.create!(event: disliked, user_id: "user_1", direction: :down)

      get "/events/#{liked.id}/recommendations"

      expect(json["data"]).to eq([])
    end

    it "returns 404 for an unknown event" do
      get "/events/0/recommendations"

      expect(response).to have_http_status(:not_found)
    end
  end
end
