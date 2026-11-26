async function loadBookshelf() {
  const select = document.getElementById('scenarioSelect');
  const res = await fetch('/api/story/bookshelf');
  const data = await res.json();
  select.innerHTML = '';
  for (const s of data.scenarios || []) {
    const opt = document.createElement('option');
    opt.value = s.scenario_key;
    opt.textContent = `${s.title} (${s.genre || s.scenario_key})`;
    select.appendChild(opt);
  }
}

async function runValidate() {
  const scenario = document.getElementById('scenarioSelect').value;
  const summary = document.getElementById('validatorSummary');
  const tbody = document.querySelector('#issuesTable tbody');
  summary.textContent = 'Validating in PostgreSQL...';
  tbody.innerHTML = '';

  const res = await fetch(`/api/admin/validate-scenario?scenario=${encodeURIComponent(scenario)}`);
  const data = await res.json();
  const count = (data.issues || []).length;
  summary.textContent = count === 0
    ? `PASS: "${scenario}" has 0 validation issues.`
    : `${data.valid ? 'WARNINGS' : 'ERRORS'}: ${count} issue(s) found for "${scenario}".`;

  for (const issue of data.issues || []) {
    const tr = document.createElement('tr');
    tr.innerHTML = `<td>${issue.severity}</td><td>${issue.check_name}</td><td>${issue.target_key}</td><td>${issue.detail}</td>`;
    tbody.appendChild(tr);
  }
}

document.getElementById('validateBtn').addEventListener('click', runValidate);
loadBookshelf().then(runValidate).catch((e) => {
  document.getElementById('validatorSummary').textContent = `Error: ${e.message}`;
});
