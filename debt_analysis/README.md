# International Debt Analysis System (IDAS)
### College Project – Full-Stack Web Application

---

## Project Structure

```
debt_analysis/
├── database/
│   └── schema.sql          ← All SQL: tables, data, views, triggers, procedures
│
├── backend/
│   ├── app.py              ← Flask REST API (Python)
│   └── requirements.txt    ← Python dependencies
│
└── frontend/
    ├── index.html          ← Dashboard (KPIs + Top Countries table)
    ├── css/
    │   └── style.css       ← All styles (dark industrial theme)
    ├── js/
    │   ├── api.js          ← Shared API helper + formatters
    │   └── dashboard.js    ← Dashboard-specific JS
    └── pages/
        ├── records.html    ← View / filter / edit / delete debt records
        ├── add-record.html ← Add debt record + add country + currency converter
        └── reports.html    ← Charts & analytical reports (Chart.js)
```

---

## Prerequisites

| Tool           | Version    | Download                          |
|----------------|------------|-----------------------------------|
| Python         | 3.9+       | https://python.org                |
| MySQL / MariaDB| 8.0+       | https://dev.mysql.com/downloads/  |
| Web browser    | Any modern | —                                 |

---

## Step-by-Step Setup

### Step 1 – Database Setup

Open MySQL Workbench or the terminal:

```bash
mysql -u root -p
```

Then run the schema file:

```sql
SOURCE /path/to/debt_analysis/database/schema.sql;
```

Or from terminal:

```bash
mysql -u root -p < database/schema.sql
```

This creates:
- All 7 tables with PKs, FKs, constraints
- 10 countries, 5 debt types, 8 currencies, 10 GDP rows, ~40 debt records
- 3 views  (vw_total_debt_usd, vw_debt_by_type, vw_yearly_comparison)
- 3 triggers (log insert, log update, threshold alert)
- 3 stored procedures (sp_add_debt_record, sp_total_debt_usd, sp_yearly_report)

---

### Step 2 – Backend Setup

```bash
cd backend

# Create a virtual environment (optional but recommended)
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Set your MySQL password in app.py (line ~25)
# DB_CONFIG = { ..., "password": "YOUR_PASSWORD", ... }

# Start the server
python app.py
```

Flask will start on **http://localhost:5000**

---

### Step 3 – Frontend Setup

No build step needed. Just open `frontend/index.html` in your browser.

**Option A – Direct file open:**
```
Open frontend/index.html in Chrome/Firefox
```

**Option B – Local dev server (recommended for CORS):**
```bash
cd frontend
python -m http.server 8080
# Then visit: http://localhost:8080
```

---

## API Endpoints Reference

| Method | Endpoint                         | Description                     |
|--------|----------------------------------|---------------------------------|
| GET    | /api/countries                   | List all countries               |
| POST   | /api/countries                   | Add a country                    |
| PUT    | /api/countries/:id               | Update a country                 |
| GET    | /api/debt-types                  | List debt types                  |
| GET    | /api/exchange-rates              | List currencies & rates          |
| GET    | /api/debt-records                | List records (filter by country/year) |
| POST   | /api/debt-records                | Add debt record                  |
| PUT    | /api/debt-records/:id            | Update debt record               |
| DELETE | /api/debt-records/:id            | Delete debt record               |
| GET    | /api/reports/top-countries       | Top N countries by total debt    |
| GET    | /api/reports/yearly-comparison   | Year-wise totals per country     |
| GET    | /api/reports/debt-by-type        | Debt breakdown by category       |
| GET    | /api/reports/average-debt        | Average yearly debt per country  |
| GET    | /api/reports/debt-to-gdp         | Debt-to-GDP ratio per year       |
| GET    | /api/reports/country/:id         | Full report for one country      |
| GET    | /api/convert?amount=X&currency=Y | Currency → USD conversion        |
| GET    | /api/logs                        | Recent audit log entries         |
| GET    | /api/alerts                      | Debt threshold alerts            |

---

## SQL Concepts Covered

| Feature           | Details                                                          |
|-------------------|------------------------------------------------------------------|
| Tables            | Countries, Debt_Types, Exchange_Rates, Debt_Records, GDP, Debt_Log, Debt_Alerts |
| Constraints       | PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK, ON DELETE CASCADE       |
| Views             | vw_total_debt_usd · vw_debt_by_type · vw_yearly_comparison       |
| Triggers          | trg_log_insert · trg_log_update · trg_threshold_alert            |
| Stored Procedures | sp_add_debt_record · sp_total_debt_usd · sp_yearly_report        |
| Queries           | JOINs, GROUP BY, aggregate functions, subqueries, ORDER BY       |

---

## Troubleshooting

**CORS errors in browser?**
→ Run the frontend via `python -m http.server 8080` instead of file://

**MySQL connection refused?**
→ Make sure MySQL is running: `sudo service mysql start`

**"Access denied" error?**
→ Set DB_CONFIG password in app.py to match your MySQL root password

**Triggers not working?**
→ Run `SHOW TRIGGERS FROM debt_analysis;` to verify they exist

---

## Technologies Used

- **Database**: MySQL 8 (SQL, Triggers, Views, Stored Procedures)
- **Backend**: Python 3 · Flask · mysql-connector-python
- **Frontend**: HTML5 · CSS3 (custom properties, grid, flexbox) · Vanilla JS
- **Charts**: Chart.js 4
- **Fonts**: Syne · DM Sans · DM Mono (Google Fonts)
