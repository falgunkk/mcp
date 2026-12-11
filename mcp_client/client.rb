# frozen_string_literal: true

require "json"
require "mcp"

server_script = File.expand_path("../mcp_server/server.rb", __dir__)
transport = MCP::Client::Stdio.new(command: "bundle", args: ["exec", "ruby", server_script])
client = MCP::Client.new(transport: transport)

def call_tool(client, tools, name, arguments = {})
  tool = tools.find { |available_tool| available_tool.name == name }
  raise "Server did not advertise the #{name} tool" unless tool

  response = client.call_tool(tool: tool, arguments: arguments)
  result = response.fetch("result")
  raise result.dig("content", 0, "text") if result["isError"]

  JSON.parse(result.fetch("content").first.fetch("text"), symbolize_names: true)
end

begin
  client.connect
  tools = client.tools
  expected_tools = %w[create_todo list_todos update_todo delete_todo]
  missing_tools = expected_tools - tools.map(&:name)
  raise "Server is missing tools: #{missing_tools.join(', ')}" unless missing_tools.empty?

  todo = call_tool(client, tools, "create_todo", title: "Learn MCP client/server")
  updated_todo = call_tool(client, tools, "update_todo", id: todo.fetch(:id), completed: true)
  todos = call_tool(client, tools, "list_todos")
  deletion = call_tool(client, tools, "delete_todo", id: todo.fetch(:id))

  puts JSON.pretty_generate(
    created: todo,
    updated: updated_todo,
    listed_count: todos.length,
    deleted: deletion,
  )
ensure
  transport.close
end
