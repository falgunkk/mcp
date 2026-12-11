# frozen_string_literal: true

require "sqlite3"
require "time"

class TodoStore
  class ValidationError < StandardError; end

  def initialize(database_path)
    @database = SQLite3::Database.new(database_path)
    @database.results_as_hash = true
    @mutex = Mutex.new
    @database.execute(<<~SQL)
      CREATE TABLE IF NOT EXISTS todos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        completed INTEGER NOT NULL DEFAULT 0 CHECK (completed IN (0, 1)),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    SQL
  end

  def list
    @mutex.synchronize do
      @database.execute("SELECT * FROM todos ORDER BY id").map { |row| serialize(row) }
    end
  end

  def create(title:)
    title = validate_title(title)
    now = timestamp

    @mutex.synchronize do
      @database.execute(
        "INSERT INTO todos (title, completed, created_at, updated_at) VALUES (?, 0, ?, ?)",
        [title, now, now],
      )
      serialize(@database.get_first_row("SELECT * FROM todos WHERE id = ?", @database.last_insert_row_id))
    end
  end

  def update(id:, title: nil, completed: nil)
    raise ValidationError, "Provide a title or completed status to update" if title.nil? && completed.nil?

    title = validate_title(title) unless title.nil?
    completed = validate_completed(completed) unless completed.nil?

    @mutex.synchronize do
      row = @database.get_first_row("SELECT * FROM todos WHERE id = ?", id)
      return nil unless row

      new_title = title.nil? ? row["title"] : title
      new_completed = completed.nil? ? row["completed"] : (completed ? 1 : 0)
      @database.execute(
        "UPDATE todos SET title = ?, completed = ?, updated_at = ? WHERE id = ?",
        [new_title, new_completed, timestamp, id],
      )
      serialize(@database.get_first_row("SELECT * FROM todos WHERE id = ?", id))
    end
  end

  def delete(id:)
    @mutex.synchronize do
      @database.execute("DELETE FROM todos WHERE id = ?", id)
      @database.changes == 1
    end
  end

  def close
    @database.close
  end

  private

  def validate_title(title)
    unless title.is_a?(String) && !title.strip.empty?
      raise ValidationError, "title must be a non-empty string"
    end

    title.strip
  end

  def validate_completed(completed)
    return completed if [true, false].include?(completed)

    raise ValidationError, "completed must be a boolean"
  end

  def timestamp
    Time.now.utc.iso8601(6)
  end

  def serialize(row)
    {
      id: row["id"],
      title: row["title"],
      completed: row["completed"] == 1,
      created_at: row["created_at"],
      updated_at: row["updated_at"],
    }
  end
end
