const API = '/api/todos';
let state = { todos: [], filter: 'all' };

const $list = document.getElementById('list');
const $form = document.getElementById('add-form');
const $newTitle = document.getElementById('new-title');
const $summary = document.getElementById('summary');
const $filters = document.querySelector('.filters');
const $clearCompleted = document.getElementById('clear-completed');
const $clearAll = document.getElementById('clear-all');

async function fetchJSON(url, options) {
  const res = await fetch(url, { headers: { 'Content-Type': 'application/json' }, ...options });
  if (!res.ok) throw new Error((await res.json()).error || res.statusText);
  return res.status === 204 ? null : res.json();
}

async function loadTodos() {
  state.todos = await fetchJSON(API);
  render();
}

function filteredTodos() {
  if (state.filter === 'active') return state.todos.filter(t => !t.completed);
  if (state.filter === 'completed') return state.todos.filter(t => t.completed);
  return state.todos;
}

function render() {
  const todos = filteredTodos();
  $list.innerHTML = '';
  for (const t of todos) {
    const li = document.createElement('li');
    li.className = 'todo';
    li.dataset.id = t.id;

    const cb = document.createElement('input');
    cb.type = 'checkbox';
    cb.checked = t.completed;
    cb.addEventListener('change', () => {
      toggleTodo(t.id, cb.checked);
    });

    const span = document.createElement('span');
    span.textContent = t.title;
    if (t.completed) {
      span.style.textDecoration = 'line-through';
      span.style.opacity = '0.6';
    }

    const del = document.createElement('button');
    del.className = 'delete-btn';
    del.textContent = 'Delete';
    del.addEventListener('click', () => removeTodo(t.id));

    const edit = document.createElement('button');
    edit.className = 'edit-btn';
    edit.textContent = 'Edit';
    edit.addEventListener('click', () => {
      const newTitle = prompt('Edit task:', t.title);
      if (newTitle !== null && newTitle.trim() !== '') {
        updateTodo(t.id, { title: newTitle.trim() });
      }
    });

    const moveUp = document.createElement('button');
    moveUp.className = 'move-btn';
    moveUp.textContent = '↑';
    moveUp.addEventListener('click', () => {
      const currentIndex = todos.indexOf(t);
      if (currentIndex > 0) {
        const temp = todos[currentIndex];
        todos[currentIndex] = todos[currentIndex - 1];
        todos[currentIndex - 1] = temp;
        render();
      }
    });

    const moveDown = document.createElement('button');
    moveDown.className = 'move-btn';
    moveDown.textContent = '↓';
    moveDown.addEventListener('click', () => {
      const currentIndex = todos.indexOf(t);
      if (currentIndex < todos.length - 1) {
        const temp = todos[currentIndex];
        todos[currentIndex] = todos[currentIndex + 1];
        todos[currentIndex + 1] = temp;
        render();
      }
    });

    li.appendChild(cb);
    li.appendChild(span);
    li.appendChild(edit);
    li.appendChild(del);
    li.appendChild(moveUp);
    li.appendChild(moveDown);
    $list.appendChild(li);
  }

  updateSummary();
}

function updateSummary() {
  const totalCount = state.todos.length;
  const completedCount = state.todos.filter(t => t.completed).length;
  const activeCount = totalCount - completedCount;

  if (totalCount === 0) {
    $summary.textContent = 'No tasks yet.';
  } else {
    $summary.textContent = `${totalCount} total, ${activeCount} active, ${completedCount} completed`;
  }
}

async function addTodo(title) {
  const todo = await fetchJSON(API, {
    method: 'POST',
    body: JSON.stringify({ title })
  });
  state.todos.unshift(todo);
  render();
}

async function toggleTodo(id, completed) {
  const todo = await fetchJSON(`${API}/${id}`, {
    method: 'PATCH',
    body: JSON.stringify({ completed })
  });
  const index = state.todos.findIndex(t => t.id === id);
  if (index !== -1) {
    state.todos[index] = todo;
    render();
  }
}

async function updateTodo(id, updates) {
  const todo = await fetchJSON(`${API}/${id}`, {
    method: 'PATCH',
    body: JSON.stringify(updates)
  });
  const index = state.todos.findIndex(t => t.id === id);
  if (index !== -1) {
    state.todos[index] = todo;
    render();
  }
}

async function removeTodo(id) {
  await fetchJSON(`${API}/${id}`, { method: 'DELETE' });
  state.todos = state.todos.filter(t => t.id !== id);
  render();
}

$form.addEventListener('submit', async (e) => {
  e.preventDefault();
  const title = $newTitle.value.trim();
  if (!title) return;
  
  try {
    await addTodo(title);
    $newTitle.value = '';
  } catch (error) {
    alert('Failed to add task: ' + error.message);
  }
});

$filters.addEventListener('click', (e) => {
  if (e.target.tagName === 'BUTTON') {
    document.querySelector('.filters .active').classList.remove('active');
    e.target.classList.add('active');
    state.filter = e.target.dataset.filter;
    render();
  }
});

$clearCompleted.addEventListener('click', async () => {
  const completedTodos = state.todos.filter(t => t.completed);
  for (const todo of completedTodos) {
    await removeTodo(todo.id);
  }
});

$clearAll.addEventListener('click', async () => {
  const allTodos = [...state.todos];
  for (const todo of allTodos) {
    await removeTodo(todo.id);
  }
});

loadTodos();
