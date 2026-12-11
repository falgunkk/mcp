# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
require_relative "../api_server/todo_store"

class TodoStoreTest < Minitest::Test
  def setup
    @directory = Dir.mktmpdir
    @store = TodoStore.new(File.join(@directory, "todos.sqlite3"))
  end

  def teardown
    @store.close
    FileUtils.remove_entry(@directory)
  end

  def test_create_list_update_and_delete_todo
    todo = @store.create(title: "Learn MCP")
    assert_equal "Learn MCP", todo[:title]
    assert_equal false, todo[:completed]
    assert_equal [todo], @store.list

    updated = @store.update(id: todo[:id], title: "Learn MCP client/server", completed: true)
    assert_equal "Learn MCP client/server", updated[:title]
    assert_equal true, updated[:completed]

    assert_equal true, @store.delete(id: todo[:id])
    assert_empty @store.list
  end

  def test_rejects_invalid_values_and_returns_nil_for_missing_todos
    assert_raises(TodoStore::ValidationError) { @store.create(title: "  ") }
    assert_raises(TodoStore::ValidationError) { @store.update(id: 1, completed: "yes") }
    assert_nil @store.update(id: 1, title: "Missing")
    assert_equal false, @store.delete(id: 1)
  end
end
