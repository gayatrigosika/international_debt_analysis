/* ============================================================
   dashboard.js – logic for index.html
   ============================================================ */

let globalTopData = [];

/* ── Boot ── */
document.addEventListener("DOMContentLoaded", async () => {
  await Promise.all([
    loadKPIs(),
    loadTopCountries(),
    loadAlerts(),
  ]);
});

/* ── KPI Cards ── */
async function loadKPIs() {
  try {
    const [topData, countries, records] = await Promise.all([
      api.topCountries(100),
      api.getCountries(),
      api.getRecords(),
    ]);

    const total = topData.reduce((s, r) => s + parseFloat(r.total_debt_usd || 0), 0);
    const avg   = total / (topData.length || 1);

    setText("kpiTotal",     fmtUSD(total));
    setText("kpiCountries", countries.length);
    setText("kpiRecords",   records.length);
    setText("kpiAvg",       fmtUSD(avg));
  } catch (e) {
    console.error("KPI load error:", e);
  }
}

/* ── Top Countries Table ── */
async function loadTopCountries() {
  const limit = document.getElementById("topLimit")?.value || 10;
  const tbody = document.getElementById("topTableBody");
  tbody.innerHTML = `<tr><td colspan="6" class="loading-cell">Loading…</td></tr>`;

  try {
    globalTopData = await api.topCountries(limit);
    const maxDebt = Math.max(...globalTopData.map(r => parseFloat(r.total_debt_usd)));
    const grandTotal = globalTopData.reduce((s, r) => s + parseFloat(r.total_debt_usd || 0), 0);

    tbody.innerHTML = globalTopData.map((row, i) => {
      const pct  = ((parseFloat(row.total_debt_usd) / grandTotal) * 100).toFixed(1);
      const barW = ((parseFloat(row.total_debt_usd) / maxDebt) * 100).toFixed(1);
      return `
        <tr>
          <td class="rank-num">${i + 1}</td>
          <td><span class="country-name">${esc(row.country_name)}</span></td>
          <td><span class="region-tag">${esc(row.region)}</span></td>
          <td class="debt-amount">${fmtUSD(row.total_debt_usd)}</td>
          <td class="share-pct">${pct}%</td>
          <td>
            <div class="debt-bar-wrap">
              <div class="debt-bar-bg">
                <div class="debt-bar-fill" style="width:${barW}%"></div>
              </div>
            </div>
          </td>
        </tr>`;
    }).join("");
  } catch (e) {
    tbody.innerHTML = `<tr><td colspan="6" class="loading-cell" style="color:#ef4444">
      Could not load data – is the backend running?<br><small>${e.message}</small></td></tr>`;
  }
}

/* ── Alerts ── */
async function loadAlerts() {
  try {
    const alerts = await api.getAlerts();
    const section = document.getElementById("alertsSection");
    if (!alerts.length) return;

    section.style.display = "block";
    document.getElementById("alertsList").innerHTML = alerts.map(a => `
      <div class="alert-item">
        <div>
          <div class="alert-msg">${esc(a.message)}</div>
          <div class="alert-meta">${esc(a.country_name)} · Debt ID ${a.debt_id} · ${fmtUSD(a.amount_usd)}</div>
        </div>
        <div class="alert-meta">${fmtDate(a.alerted_at)}</div>
      </div>`).join("");
  } catch { /* alerts table may be empty – silently ignore */ }
}

/* ── Helpers ── */
function setText(id, val) {
  const el = document.getElementById(id);
  if (el) el.textContent = val;
}
function esc(s) {
  return String(s ?? "")
    .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}
function fmtDate(dt) {
  if (!dt) return "";
  return new Date(dt).toLocaleString();
}
