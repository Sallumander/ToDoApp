# To‑Do Tracker (Flask + SQLite + Vanilla JS)

## Quickstart

```bash
# 1) Create and activate a virtualenv (recommended)
python -m venv .venv
# Windows: .venv\Scripts\activate
# macOS/Linux:
source .venv/bin/activate

# 2) Install dependencies
pip install -r requirements.txt

# 3) Run the app
python app.py
# App runs at http://localhost:5000
```

The app stores data in `todos.db` (SQLite) in the project root.

## API (same as the Node version)

- `GET /api/todos` → list todos
- `POST /api/todos` body: `{ "title": "Buy milk" }` → create
- `PATCH /api/todos/:id` body: `{ "title": "…", "completed": true|false }` → update
- `DELETE /api/todos/:id` → delete
