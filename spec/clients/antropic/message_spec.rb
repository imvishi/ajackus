require "rails_helper"

RSpec.describe Antropic::Message do
  subject(:message) { described_class.new(prompt: "Hi", schema: {}) }

  def claude_answers(text, stop_reason: "end_turn")
    allow(message).to receive(:post).and_return("stop_reason" => stop_reason, "content" => [ { "type" => "text", "text" => text } ])
  end

  it "returns the parsed JSON answer" do
    claude_answers('{"events": []}')

    expect(message.call).to eq("events" => [])
  end

  it "raises Error when Claude stops early or answers with invalid JSON" do
    claude_answers('{"events": [', stop_reason: "max_tokens")
    expect { message.call }.to raise_error(Antropic::Error, /max_tokens/)

    claude_answers('{"events": [')
    expect { message.call }.to raise_error(Antropic::Error, /invalid JSON/)
  end

  it "sends the key from ANTHROPIC_KEY" do
    stub_const("ENV", ENV.to_h.merge("ANTHROPIC_KEY" => "sk-test"))
    sent = nil
    allow_any_instance_of(Net::HTTP).to receive(:request) do |_, request|
      sent = request
      Net::HTTPServiceUnavailable.new("1.1", "503", "Unavailable")
    end

    expect { message.call }.to raise_error(Antropic::Error, /503/)
    expect(sent["x-api-key"]).to eq("sk-test")
  end
end
