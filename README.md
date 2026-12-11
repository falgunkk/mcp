# Todo API + MCP server (Ruby)

This project has three pieces, separated into folders:

- `api_server/`: a local HTTP API backed by SQLite.
- `mcp_server/`: an MCP server that exposes Todo API operations as tools.
- `mcp_client/`: a small MCP client that tests the tools end to end.

The MCP server uses the [official Ruby SDK](https://github.com/modelcontextprotocol/ruby-sdk).

## Run it

Install dependencies:

```sh
bundle install
```

Start the Todo API in one terminal:

```sh
bundle exec ruby api_server/server.rb
```

In another terminal, run the MCP client smoke test:

```sh
bundle exec ruby mcp_client/client.rb
```

The API listens on `http://127.0.0.1:4567` and stores data in `todos.sqlite3`.
The MCP client starts `mcp_server/server.rb` as a subprocess; that server
communicates with the API over HTTP.

## Todo API

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/todos` | List todos |
| `POST` | `/todos` | Create a todo with a JSON `title` |
| `PATCH` | `/todos/:id` | Edit a todo's `title` and/or `completed` status |
| `DELETE` | `/todos/:id` | Delete a todo |

The API binds to localhost by default. Configure `TODO_API_HOST`,
`TODO_API_PORT`, or `TODO_DB_PATH` to change its bind address, port, or database
file. Set `TODO_API_URL` for the MCP server if the API runs at a different URL.

## MCP tools

The MCP server exposes `create_todo`, `list_todos`, `update_todo`, and
`delete_todo`. It uses the stdio transport, so an MCP host starts it as a
subprocess. The Todo API must already be running.

## What happens

1. The MCP client initializes a session with the MCP server.
2. The client discovers the Todo tools.
3. It creates a todo, marks it complete, lists todos, and deletes that todo.
4. The MCP server translates each tool call into an HTTP request to the API.

MCP messages use JSON-RPC. With stdio, protocol messages travel over the
MCP server process's stdin and stdout, so it must not print unrelated logs to
stdout.

To connect an LLM host, add `mcp_server/server.rb` as a stdio MCP server in
that host's configuration. This repository includes a workspace `.mcp.json`
for VS Code GitHub Copilot. Start the Todo API first, then reload the MCP
configuration in VS Code and approve the `todo` server when prompted.

Try asking Copilot: “Create a todo called ‘Learn MCP’, then list my todos.”
