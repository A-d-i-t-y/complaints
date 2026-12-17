const API = window.APP_CONFIG.API_URL;
const $ = (id) => document.getElementById(id);

async function checkApi() {
  try {
    const r = await fetch(`${API}/api/ready`);
    const d = await r.json();
    $('api-status').textContent = r.ok ? `API OK (${d.store})` : 'API not ready';
    $('api-status').className = 'badge ' + (r.ok ? 'ok' : 'bad');
  } catch {
    $('api-status').textContent = 'API unreachable';
    $('api-status').className = 'badge bad';
  }
}

async function load() {
  const status = $('filter').value;
  try {
    const r = await fetch(`${API}/api/complaints${status ? '?status=' + status : ''}`);
    render(await r.json());
  } catch {
    $('list').innerHTML = '<li class="empty">Could not reach the API.</li>';
  }
}

function render(items) {
  const ul = $('list');
  if (!items.length) { ul.innerHTML = '<li class="empty">No complaints</li>'; return; }
  ul.innerHTML = '';
  items.forEach((c) => {
    const li = document.createElement('li');
    li.innerHTML = `
      <div>
        <strong></strong> <span class="tag"></span>
        <p></p>
        <small></small>
      </div>
      <div class="actions">
        <select>
          <option value="open">Open</option>
          <option value="in_progress">In progress</option>
          <option value="resolved">Resolved</option>
        </select>
        <button class="del">Delete</button>
      </div>`;
    li.querySelector('strong').textContent = c.title;
    li.querySelector('.tag').textContent = c.category;
    li.querySelector('p').textContent = c.description;
    li.querySelector('small').textContent = `Room ${c.roomNo} - ${new Date(c.createdAt).toLocaleString()}`;
    const sel = li.querySelector('select');
    sel.value = c.status;
    sel.className = c.status;
    sel.onchange = async () => {
      await fetch(`${API}/api/complaints/${c.id}/status`, {
        method: 'PATCH', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ status: sel.value }),
      });
      load();
    };
    li.querySelector('.del').onclick = async () => {
      if (!confirm('Delete this complaint?')) return;
      await fetch(`${API}/api/complaints/${c.id}`, { method: 'DELETE' });
      load();
    };
    ul.appendChild(li);
  });
}

$('complaint-form').addEventListener('submit', async (e) => {
  e.preventDefault();
  $('form-error').textContent = '';
  const body = {
    title: $('title').value, description: $('description').value,
    category: $('category').value, roomNo: $('roomNo').value,
  };
  const r = await fetch(`${API}/api/complaints`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body),
  });
  if (!r.ok) { $('form-error').textContent = (await r.json()).errors.join(', '); return; }
  e.target.reset();
  load();
});

$('filter').addEventListener('change', load);
checkApi();
load();
