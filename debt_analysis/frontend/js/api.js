/* ============================================================
   api.js – shared API helper
   Base URL points to the Flask backend on port 5000
   ============================================================ */

const API_BASE = "http://localhost:5000/api";

/** Generic fetch wrapper – returns parsed JSON or throws */
async function apiFetch(path, options = {}) {
  const res = await fetch(API_BASE + path, {
    headers: { "Content-Type": "application/json", ...(options.headers || {}) },
    ...options,
  });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
  return data;
}

/* ── Convenience methods ── */
const api = {
  /* Countries */
  getCountries:   () => apiFetch("/countries"),
  addCountry:     (body) => apiFetch("/countries", { method: "POST", body: JSON.stringify(body) }),
  updateCountry:  (id, body) => apiFetch(`/countries/${id}`, { method: "PUT", body: JSON.stringify(body) }),

  /* Debt Types */
  getDebtTypes:   () => apiFetch("/debt-types"),

  /* Exchange Rates */
  getRates:       () => apiFetch("/exchange-rates"),

  /* Debt Records */
  getRecords:     (params = {}) => {
    const qs = new URLSearchParams(params).toString();
    return apiFetch("/debt-records" + (qs ? "?" + qs : ""));
  },
  addRecord:      (body) => apiFetch("/debt-records", { method: "POST", body: JSON.stringify(body) }),
  updateRecord:   (id, body) => apiFetch(`/debt-records/${id}`, { method: "PUT", body: JSON.stringify(body) }),
  deleteRecord:   (id) => apiFetch(`/debt-records/${id}`, { method: "DELETE" }),

  /* Reports */
  topCountries:   (limit = 10) => apiFetch(`/reports/top-countries?limit=${limit}`),
  yearlyComparison: () => apiFetch("/reports/yearly-comparison"),
  debtByType:     () => apiFetch("/reports/debt-by-type"),
  averageDebt:    () => apiFetch("/reports/average-debt"),
  debtToGdp:      () => apiFetch("/reports/debt-to-gdp"),
  countryReport:  (id) => apiFetch(`/reports/country/${id}`),

  /* Utilities */
  getLogs:        () => apiFetch("/logs"),
  getAlerts:      () => apiFetch("/alerts"),
  convert:        (amount, currency) => apiFetch(`/convert?amount=${amount}&currency=${currency}`),
};

/* ── Toast notification helper ── */
function showToast(msg, type = "success") {
  let t = document.getElementById("toast");
  if (!t) {
    t = document.createElement("div");
    t.id = "toast";
    document.body.appendChild(t);
  }
  t.textContent = msg;
  t.className = type === "error" ? "error" : "";
  t.classList.add("show");
  clearTimeout(t._timer);
  t._timer = setTimeout(() => t.classList.remove("show"), 3200);
}

/* ── Format large numbers as $X.XB / $X.XT ── */
function fmtUSD(n) {
  if (n === null || n === undefined) return "—";
  n = parseFloat(n);
  if (n >= 1e12) return "$" + (n / 1e12).toFixed(2) + "T";
  if (n >= 1e9)  return "$" + (n / 1e9).toFixed(2) + "B";
  if (n >= 1e6)  return "$" + (n / 1e6).toFixed(2) + "M";
  return "$" + n.toLocaleString();
}

function fmtNum(n) {
  return parseFloat(n).toLocaleString(undefined, { maximumFractionDigits: 2 });
}
