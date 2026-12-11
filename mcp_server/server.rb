# frozen_string_literal: true

require "json"
require "mcp"
require_relative "todo_api_client"

api = TodoApiClient.new(ENV.fetch("TODO_API_URL", "http://127.0.0.1:4567"))

def api_tool_response
  result = yield
  MCP::Tool::Response.new([
    {
      type: "text",
      text: JSON.pretty_generate(result),
    },
  ])
rescue TodoApiClient::Error, Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, Timeout::Error => e
  MCP::Tool::Response.new([
    {
      type: "text",
      text: "Todo API request failed: #{e.message}",
    },
  ], error: true)
end

server = MCP::Server.new(
  name: "todo-mcp-server",
  version: "1.0.0",
)

server.define_tool(
  name: "create_todo",
  description: "Create a todo item",
  input_schema: {
    properties: {
      title: { type: "string", description: "The todo title" },
    },
    required: ["title"],
  },
) do |title:|
  api_tool_response { api.create_todo(title: title) }
end

server.define_tool(
  name: "list_todos",
  description: "List all todo items",
  input_schema: { properties: {} },
) do
  api_tool_response { api.list_todos }
end

server.define_tool(
  name: "update_todo",
  description: "Update a todo item's title or completed status",
  input_schema: {
    properties: {
      id: { type: "integer", description: "The todo ID" },
      title: { type: "string", description: "The new title" },
      completed: { type: "boolean", description: "Whether the todo is complete" },
    },
    required: ["id"],
  },
) do |id:, title: nil, completed: nil|
  api_tool_response { api.update_todo(id: id, title: title, completed: completed) }
end

server.define_tool(
  name: "delete_todo",
  description: "Delete a todo item by ID",
  input_schema: {
    properties: {
      id: { type: "integer", description: "The todo ID" },
    },
    required: ["id"],
  },
) do |id:|
  api_tool_response { api.delete_todo(id: id) }
end

MCP::Server::Transports::StdioTransport.new(server).open
