# frozen_string_literal: true

require "fileutils"
require "json"
require "sinatra/base"
require_relative "todo_store"

class TodoApi < Sinatra::Base
  configure do
    database_path = File.expand_path(ENV.fetch("TODO_DB_PATH", "../todos.sqlite3"), __dir__)
    FileUtils.mkdir_p(File.dirname(database_path))

    set :bind, ENV.fetch("TODO_API_HOST", "127.0.0.1")
    set :port, Integer(ENV.fetch("TODO_API_PORT", "4567"))
    set :server, :puma
    set :logging, false
    set :store, TodoStore.new(database_path)
  end

  before do
    content_type "application/json"
    headers "Cache-Control" => "no-store"
  end

  helpers do
    def request_attributes
      attributes = JSON.parse(request.body.read)
      halt 400, JSON.generate(error: "Request body must be a JSON object") unless attributes.is_a?(Hash)

      attributes
    end

    def todo_id
      halt 400, JSON.generate(error: "Todo ID must be a positive integer") unless params["id"].match?(/\A[1-9]\d*\z/)

      Integer(params["id"], 10)
    end
  end

  get "/todos" do
    JSON.generate(settings.store.list)
  end

  post "/todos" do
    attributes = request_attributes
    halt 400, JSON.generate(error: "title is required") unless attributes.key?("title")

    status 201
    JSON.generate(settings.store.create(title: attributes["title"]))
  end

  patch "/todos/:id" do
    attributes = request_attributes
    unknown_fields = attributes.keys - %w[title completed]
    unless unknown_fields.empty?
      halt 400, JSON.generate(error: "Unknown field(s): #{unknown_fields.join(', ')}")
    end

    todo = settings.store.update(
      id: todo_id,
      title: attributes["title"],
      completed: attributes["completed"],
    )
    halt 404, JSON.generate(error: "Todo not found") unless todo

    JSON.generate(todo)
  end

  delete "/todos/:id" do
    halt 404, JSON.generate(error: "Todo not found") unless settings.store.delete(id: todo_id)

    status 204
    ""
  end

  error JSON::ParserError do
    status 400
    JSON.generate(error: "Request body must be valid JSON")
  end

  error TodoStore::ValidationError do
    status 400
    JSON.generate(error: env.fetch("sinatra.error").message)
  end

  not_found do
    status 404
    JSON.generate(error: "Route not found")
  end
end
