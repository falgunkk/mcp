# frozen_string_literal: true

require "json"
require "net/http"

class TodoApiClient
  class Error < StandardError; end

  def initialize(base_url)
    @base_url = URI(base_url)
    raise ArgumentError, "TODO_API_URL must use http or https" unless %w[http https].include?(@base_url.scheme)
  end

  def create_todo(title:)
    request(Net::HTTP::Post, "/todos", { title: title })
  end

  def list_todos
    request(Net::HTTP::Get, "/todos")
  end

  def update_todo(id:, title: nil, completed: nil)
    attributes = {}
    attributes[:title] = title unless title.nil?
    attributes[:completed] = completed unless completed.nil?
    request(Net::HTTP::Patch, "/todos/#{Integer(id)}", attributes)
  end

  def delete_todo(id:)
    request(Net::HTTP::Delete, "/todos/#{Integer(id)}")
    { id: Integer(id), deleted: true }
  end

  private

  def request(request_class, path, body = nil)
    uri = @base_url.dup
    uri.path = "#{@base_url.path.to_s.sub(%r{/\z}, '')}#{path}"
    request = request_class.new(uri)
    if body
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(body)
    end

    response = Net::HTTP.start(
      uri.host,
      uri.port,
      use_ssl: uri.scheme == "https",
      open_timeout: 2,
      read_timeout: 5,
    ) { |http| http.request(request) }

    unless response.is_a?(Net::HTTPSuccess)
      message = begin
        parse_json(response.body).fetch(:error, "Todo API returned HTTP #{response.code}")
      rescue Error
        "Todo API returned HTTP #{response.code}"
      end
      raise Error, message
    end

    return nil if response.body.to_s.empty?

    parse_json(response.body)
  end

  def parse_json(body)
    JSON.parse(body, symbolize_names: true)
  rescue JSON::ParserError
    raise Error, "Todo API returned invalid JSON"
  end
end
