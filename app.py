from flask import Flask, jsonify, request, send_from_directory
import sqlite3
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
DB_PATH = BASE_DIR / "todos.db"

app = Flask(__name__, static_folder="public", static_url_path="/public")

def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn

def init_db():
    conn = get_db()
    conn.execute(
        '''
        CREATE TABLE IF NOT EXISTS todos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 0,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
        '''
    )
    conn.commit()
    conn.close()

def row_to_todo(row):
    return {
        "id": row["id"],
        "title": row["title"],
        "completed": bool(row["completed"]),
        "created_at": row["created_at"],
    }

@app.route('/')
def index():
    return send_from_directory(app.static_folder, 'index.html')

@app.get('/api/todos')
def list_todos():
    conn = get_db()
    current = conn.execute('SELECT * FROM todos ORDER BY created_at DESC, id DESC')
    rows = current.fetchall()
    conn.close()
    return jsonify([row_to_todo(r) for r in rows])

@app.post('/api/todos')
def create_todo():
    data = request.get_json(silent=True) or {}
    title = (data.get('title') or '').strip()
    if not title:
        return jsonify({"error": "Title is required"}), 400

    conn = get_db()
    current = conn.execute('INSERT INTO todos (title) VALUES (?)', (title,))
    todo_id = current.lastrowid
    conn.commit()

    row = conn.execute('SELECT * FROM todos WHERE id = ?', (todo_id,)).fetchone()
    conn.close()
    return jsonify(row_to_todo(row)), 201

@app.patch('/api/todos/<int:todo_id>')
def update_todo(todo_id):
    data = request.get_json(silent=True) or {}
    title = data.get('title', None)
    completed = data.get('completed', None)

    sets = []
    vals = []

    if title is not None:
        t = (title or '').strip()
        if not t:
            return jsonify({"error": "Title cannot be empty"}), 400
        sets.append('title = ?')
        vals.append(t)

    if completed is not None:
        sets.append('completed = ?')
        vals.append(1 if bool(completed) else 0)

    if not sets:
        return jsonify({"error": "Nothing to update"}), 400

    vals.append(todo_id)

    conn = get_db()
    current = conn.execute('UPDATE todos SET ' + ', '.join(sets) + ' WHERE id = ?', vals)
    if current.rowcount == 0:
        conn.close()
        return jsonify({"error": "Not found"}), 404

    row = conn.execute('SELECT * FROM todos WHERE id = ?', (todo_id,)).fetchone()
    conn.close()
    return jsonify(row_to_todo(row))

@app.delete('/api/todos/<int:todo_id>')
def delete_todo(todo_id):
    conn = get_db()
    current = conn.execute('DELETE FROM todos WHERE id = ?', (todo_id,))
    if current.rowcount == 0:
        conn.close()
        return jsonify({"error": "Not found"}), 404
    conn.commit()
    conn.close()
    return ('', 204)

@app.route('/<path:filename>')
def serve_static(filename):
    return send_from_directory(app.static_folder, filename)

if __name__ == '__main__':
    print("Starting Flask Todo App...")
    init_db()
    app.run(host='127.0.0.1', port=5000, debug=True)
