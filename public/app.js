const API = '/api/todos';
let state = { todos: [], filter: 'all' };

const $list = document.getElementById('list');
const $form = document.getElementById('add-form');
const $newTitle = document.getElementById('new-title');
const $summary = document.getElementById('summary');
const $filters = document.querySelector('.filters');
const $clearCompleted = document.getElementById('clear-completed');
const $clearAll = document.getElementById('clear-all');
const $breakdownBtn = document.getElementById('breakdown-btn');
const $breakdownModal = document.getElementById('breakdown-modal');
const $breakdownInput = document.getElementById('breakdown-input');
const $breakdownSubmit = document.getElementById('breakdown-submit');
const $breakdownCancel = document.getElementById('breakdown-cancel');
const $breakdownLoading = document.getElementById('breakdown-loading');

// API key modal elements (removed for local AI)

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

    const title = document.createElement('textarea');
    title.value = t.title;
    title.className = 'title' + (t.completed ? ' completed' : '');
    title.readOnly = true; // Make read-only by default
    title.rows = 1; 
    

    const autoResize = () => {
      title.style.height = 'auto';
      title.style.height = title.scrollHeight + 'px';
    };
    

    setTimeout(autoResize, 0);
    
    title.addEventListener('input', autoResize);
    title.addEventListener('blur', async () => {
      const newTitle = title.value.trim();
      if (newTitle && newTitle !== t.title) {
        // Immediately save to database when editing is done
        await updateTitle(t.id, newTitle);
        t.title = newTitle; // Update local reference
      } else if (!newTitle) {
        // If empty, restore original title
        title.value = t.title;
      }
      title.readOnly = true;
      title.classList.remove('editing');
    });
    title.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') { e.preventDefault(); title.blur(); }
      if (e.key === 'Escape') { 
        e.preventDefault(); 
        title.value = t.title; 
        title.readOnly = true;
        title.classList.remove('editing');
        title.blur(); 
      }
    });

    const actions = document.createElement('div');
    actions.className = 'actions';

    const del = document.createElement('button');
    del.className = 'btn danger';
    del.textContent = 'Delete';
    del.addEventListener('click', () => removeTodo(t.id));

    const edit = document.createElement('button');
    edit.className = 'btn onitem';
    edit.textContent = 'Edit';
    edit.addEventListener('click', () => {
      if (title.readOnly) {
        // Enable editing
        title.readOnly = false;
        title.classList.add('editing');
        title.focus();
        title.setSelectionRange(title.value.length, title.value.length);
        autoResize(); // Ensure proper sizing when editing starts
      } else {
        // Save and disable editing
        title.blur();
      }
    });
    
    const moveUp = document.createElement('button');
    moveUp.className = 'btn move';
    moveUp.textContent = '↑';
    moveUp.addEventListener('click', () => {
      const idx = state.todos.findIndex(item => item.id === t.id);
      if (idx > 0) {
        // Normal move up: swap with item above
        [state.todos[idx], state.todos[idx - 1]] = [state.todos[idx - 1], state.todos[idx]];
      } else if (idx === 0 && state.todos.length > 1) {
        // Wrap to bottom: move first item to last position
        const item = state.todos.shift(); // Remove from start
        state.todos.push(item); // Add to end
      }
      render();
    });
 
    const moveDown = document.createElement('button');
    moveDown.className = 'btn move';
    moveDown.textContent = '↓';
    moveDown.addEventListener('click', () => {
      const idx = state.todos.findIndex(item => item.id === t.id);
      if (idx >= 0 && idx < state.todos.length - 1) {
        // Normal move down: swap with item below
        [state.todos[idx], state.todos[idx + 1]] = [state.todos[idx + 1], state.todos[idx]];
      } else if (idx === state.todos.length - 1 && state.todos.length > 1) {
        // Wrap to top: move last item to first position
        const item = state.todos.pop(); // Remove from end
        state.todos.unshift(item); // Add to start
      }
      render();
    });

    if (state.todos.length <= 1) {
    
      moveUp.style.display = 'none';
      moveDown.style.display = 'none';
   
    }

    actions.appendChild(moveUp);
    actions.appendChild(moveDown);
    actions.appendChild(edit);
    actions.appendChild(del);
    li.appendChild(cb);
    li.appendChild(title);
    li.appendChild(actions);
    $list.appendChild(li);
  }

  updateSummary();
}

function updateSummary() {
  const total = state.todos.length;
  const completed = state.todos.filter(t => t.completed).length;
  const active = total - completed;
  $summary.textContent = `${active} active • ${completed} completed • ${total} total`;
}

async function addTodo(title) {
  const todo = await fetchJSON(API, { method: 'POST', body: JSON.stringify({ title }) });
  state.todos.unshift(todo);
  render();
}

async function toggleTodo(id, completed) {
  const updated = await fetchJSON(`${API}/${id}`, { method: 'PATCH', body: JSON.stringify({ completed }) });
  const idx = state.todos.findIndex(t => t.id === id);
  if (idx >= 0) state.todos[idx] = updated;
  
  // Instead of full re-render, just update the specific todo item
  const todoElement = document.querySelector(`li[data-id="${id}"]`);
  if (todoElement) {
    const titleElement = todoElement.querySelector('.title');
    if (completed) {
      titleElement.classList.add('completed');
    } else {
      titleElement.classList.remove('completed');
    }
  }
  
  // Update summary without full re-render
  updateSummary();
}

async function updateTitle(id, title) {
  const updated = await fetchJSON(`${API}/${id}`, { method: 'PATCH', body: JSON.stringify({ title }) });
  const idx = state.todos.findIndex(t => t.id === id);
  if (idx >= 0) state.todos[idx] = updated;
  // Don't call render() here - let the caller decide when to re-render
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
  await addTodo(title);
  $newTitle.value = '';
  $newTitle.focus();
});

$filters.addEventListener('click', (e) => {
  if (e.target.tagName !== 'BUTTON') return;
  for (const btn of $filters.querySelectorAll('button')) btn.classList.remove('active');
  e.target.classList.add('active');
  state.filter = e.target.dataset.filter || 'all';
  render();
});

$clearCompleted.addEventListener('click', async () => {
  // Clear completed todos
  const completed = state.todos.filter(t => t.completed);
  for (const t of completed) { 
    await removeTodo(t.id); 
  }
});

$clearAll.addEventListener('click', async () => {
  // Clear ALL todos 
  const allTodos = state.todos.slice(); 
  for (const t of allTodos) { 
    await removeTodo(t.id); 
  }
});


$breakdownBtn.addEventListener('click', () => {
  // Directly show breakdown modal (no API key needed for local AI)
  $breakdownModal.classList.add('show');
  $breakdownInput.focus();
});

$breakdownCancel.addEventListener('click', () => {
  $breakdownModal.classList.remove('show');
  $breakdownInput.value = '';
  $breakdownLoading.classList.add('hidden');
});

$breakdownModal.addEventListener('click', (e) => {
  if (e.target === $breakdownModal) {
    $breakdownCancel.click();
  }
});

// Breakdown Modal Handlers

$breakdownSubmit.addEventListener('click', async () => {
  console.log('🎯 Breakdown submit clicked!');
  
  const task = $breakdownInput.value.trim();
  console.log('📝 Task:', task);
  
  if (!task) {
    console.log('❌ No task entered');
    return;
  }
  
  try {
    console.log('🚀 Starting breakdown process...');
    $breakdownLoading.classList.remove('hidden');
    $breakdownSubmit.disabled = true;
    
    console.log('📡 Making API call to /api/breakdown-task');
    const response = await fetchJSON('/api/breakdown-task', {
      method: 'POST',
      body: JSON.stringify({ task })
    });
    
    console.log('✅ API response received:', response);
    
    // Add all subtasks as new todos
    const subtasks = response.subtasks || [];
    console.log('📋 Subtasks to add:', subtasks);
    
    for (const subtask of subtasks) {
      console.log('➕ Adding subtask:', subtask);
      await addTodo(subtask);
    }
    
    console.log('✅ All subtasks added successfully');
    
    // Close modal and reset
    $breakdownModal.classList.remove('show');
    $breakdownInput.value = '';
    
  } catch (error) {
    console.error('💥 Error in breakdown:', error);
    
    // Show error message to user
    let errorMessage = 'Failed to break down task.';
    
    if (error.message.includes('AI model')) {
      errorMessage = 'AI model is loading. Please try again in a moment.';
    } else {
      errorMessage = 'Error: ' + error.message;
    }
    
    alert(errorMessage);
  } finally {
    console.log('🏁 Cleanup: hiding loading, enabling button');
    $breakdownLoading.classList.add('hidden');
    $breakdownSubmit.disabled = false;
  }
});


$breakdownInput.addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && e.ctrlKey) {
    e.preventDefault();
    $breakdownSubmit.click();
  }
  if (e.key === 'Escape') {
    $breakdownCancel.click();
  }
});


loadTodos().catch(err => {
  alert('Failed to load todos: ' + err.message);
  console.error(err);
});
