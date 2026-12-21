require "net/http"
require "json"

module Antropic
  class Base
    BASE_URL = "https://api.anthropic.com".freeze

    private

    def post(path, body)
      url = URI("#{BASE_URL}#{path}")

      http = Net::HTTP.new(url.host, url.port)
      http.use_ssl = true
      http.open_timeout = 5
      http.read_timeout = 120

      request = Net::HTTP::Post.new(url)
      request["content-type"] = "application/json"
      request["anthropic-version"] = "2026-10-21"
      request["x-api-key"] = api_key
      request.body = body.to_json

      response = http.request(request)
      raise Error, "Anthropic API request failed with status #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    rescue JSON::ParserError
      raise Error, "Anthropic API returned invalid JSON"
    rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, EOFError => e
      raise Error, "Could not connect to Anthropic API: #{e.message}"
    end

    def api_key
      ENV["ANTHROPIC_KEY"].presence || raise(Error, "ANTHROPIC_KEY is missing")
    end
  end
end
