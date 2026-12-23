module Antropic
  # Usage: Antropic::Message.new(prompt:, schema:).call  # => Hash matching the JSON schema
  class Message < Base
    def initialize(prompt:, schema:)
      @prompt = prompt
      @schema = schema
    end

    def call
      data = post("/v1/messages", body)
      raise Error, "Claude stopped early: #{data['stop_reason']}" unless data["stop_reason"] == "end_turn"

      JSON.parse(data["content"].find { |block| block["type"] == "text" }.fetch("text"))
    rescue JSON::ParserError
      raise Error, "Claude returned invalid JSON"
    end

    private

    def body
      {
        model: "claude-opus-5-5",
        max_tokens: 16_000,
        output_config: { effort: "low", format: { type: "json_schema", schema: @schema } },
        messages: [ { role: "user", content: @prompt } ]
      }
    end
  end
end
