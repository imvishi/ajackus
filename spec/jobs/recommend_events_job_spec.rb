require "rails_helper"

RSpec.describe RecommendEventsJob do
  include ActiveJob::TestHelper

  let(:user_id) { "user_1" }
  let!(:liked) { create_event(title: "Techno night") }
  let(:client) { instance_double(Antropic::Message) }
  let(:prompts) { [] }

  before do
    allow(Antropic::Message).to receive(:new) do |prompt:, **|
      prompts << prompt
      client
    end
  end

  def vote(command, event = liked)
    Rails.configuration.command_bus.call(command.new(event_id: event.id, user_id: user_id))
  end

  def like = vote(Voting::Commands::UpvoteEvent)

  def pick(event)
    { "event_id" => event.id, "reason" => "Also techno" }
  end

  def claude_picks(*picks)
    allow(client).to receive(:call).and_return("events" => picks)
  end

  def suggested_ids = Recommendation.order(:id).pluck(:event_id)

  it "is only enqueued by a like, without calling Claude in the request" do
    expect { like }.to have_enqueued_job(described_class).once
    expect { vote(Voting::Commands::DownvoteEvent) }.not_to have_enqueued_job(described_class)
    expect(Antropic::Message).not_to have_received(:new)
  end

  it "saves the first 3 picks with their reasons, ignoring repeated and unknown ids" do
    events = Array.new(4) { create_event }
    claude_picks(pick(events[0]), pick(events[0]), pick(liked), *events[1..].map { |event| pick(event) })

    perform_enqueued_jobs { like }

    expect(suggested_ids).to eq(events.first(3).map(&:id))
    expect(Recommendation.first).to have_attributes(user_id: user_id, source_event: liked, reason: "Also techno")
  end

  it "does not offer Claude disliked or past events" do
    create_event(title: "Good one")
    create_event(title: "Past one", starts_at: 1.day.ago)
    vote(Voting::Commands::DownvoteEvent, create_event(title: "Disliked one"))
    claude_picks

    perform_enqueued_jobs { like }

    expect(prompts.sole).to include("Good one")
    expect(prompts.sole).not_to include("Past one")
    expect(prompts.sole).not_to include("Disliked one")
  end

  it "keeps the vote and retries when Claude fails, saving once" do
    event = create_event
    attempts = 0
    allow(client).to receive(:call) do
      (attempts += 1) == 1 ? raise(Antropic::Error, "down") : { "events" => [ pick(event) ] }
    end

    perform_enqueued_jobs { like }

    expect(attempts).to eq(2)
    expect(liked.reload.upvotes_count).to eq(1)
    expect(suggested_ids).to eq([ event.id ])
  end

  it "saves nothing new when the event is liked again" do
    event = create_event
    claude_picks(pick(event))

    perform_enqueued_jobs do
      like
      vote(Voting::Commands::RemoveVote)
      like
    end

    expect(suggested_ids).to eq([ event.id ])
    expect(client).to have_received(:call).once
  end

  it "does nothing when the like was withdrawn before the job ran" do
    create_event
    like
    vote(Voting::Commands::RemoveVote)

    perform_enqueued_jobs

    expect(Antropic::Message).not_to have_received(:new)
  end
end
