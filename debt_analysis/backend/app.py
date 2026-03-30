"""
============================================================
  INTERNATIONAL DEBT ANALYSIS SYSTEM
  Backend: app.py  (Flask REST API)
  Run:  python app.py
============================================================
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
import mysql.connector
from mysql.connector import Error
import os

# ----------------------------------------------------------
# App setup
# ----------------------------------------------------------
app = Flask(__name__)
CORS(app)   # Allow cross-origin requests from the frontend

# ----------------------------------------------------------
# Database configuration  – change these to your local creds
# ----------------------------------------------------------
DB_CONFIG = {
    "host":     os.getenv("DB_HOST",     "localhost"),
    "user":     os.getenv("DB_USER",     "root"),
    "password": os.getenv("DB_PASSWORD", ""),        # ← set your MySQL password
    "database": os.getenv("DB_NAME",     "debt_analysis"),
}


def get_db():
    """Return a fresh MySQL connection."""
    return mysql.connector.connect(**DB_CONFIG)


def query(sql, params=(), fetch_one=False, commit=False):
    """
    Helper that opens a connection, runs one query, and closes it.
    Returns rows (list of dicts) or last-insert-id on commit.
    """
    conn = get_db()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(sql, params)
        if commit:
            conn.commit()
            return cursor.lastrowid
        if fetch_one:
            return cursor.fetchone()
        return cursor.fetchall()
    finally:
        cursor.close()
        conn.close()


# ===========================================================
# UTILITY
# ===========================================================

def convert_to_usd(amount, currency):
    """Convert amount in given currency to USD using DB rate."""
    row = query(
        "SELECT rate_to_usd FROM Exchange_Rates WHERE currency = %s",
        (currency,), fetch_one=True
    )
    if not row:
        return None
    return round(float(amount) * float(row["rate_to_usd"]), 2)


# ===========================================================
# ROUTES – Countries
# ===========================================================

@app.route("/api/countries", methods=["GET"])
def get_countries():
    """Return all countries."""
    rows = query("SELECT * FROM Countries ORDER BY country_name")
    return jsonify(rows)


@app.route("/api/countries", methods=["POST"])
def add_country():
    """
    Add a new country.
    Body JSON: { "country_name": "...", "region": "..." }
    """
    data = request.get_json()
    country_name = data.get("country_name", "").strip()
    region       = data.get("region", "").strip()

    if not country_name or not region:
        return jsonify({"error": "country_name and region are required"}), 400

    try:
        new_id = query(
            "INSERT INTO Countries (country_name, region) VALUES (%s, %s)",
            (country_name, region), commit=True
        )
        return jsonify({"message": "Country added", "country_id": new_id}), 201
    except Error as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/countries/<int:country_id>", methods=["PUT"])
def update_country(country_id):
    """Update country name or region."""
    data = request.get_json()
    fields, values = [], []

    if "country_name" in data:
        fields.append("country_name = %s")
        values.append(data["country_name"])
    if "region" in data:
        fields.append("region = %s")
        values.append(data["region"])

    if not fields:
        return jsonify({"error": "No fields to update"}), 400

    values.append(country_id)
    query(f"UPDATE Countries SET {', '.join(fields)} WHERE country_id = %s",
          tuple(values), commit=True)
    return jsonify({"message": "Country updated"})


# ===========================================================
# ROUTES – Debt Types
# ===========================================================

@app.route("/api/debt-types", methods=["GET"])
def get_debt_types():
    return jsonify(query("SELECT * FROM Debt_Types ORDER BY type_name"))


# ===========================================================
# ROUTES – Exchange Rates
# ===========================================================

@app.route("/api/exchange-rates", methods=["GET"])
def get_exchange_rates():
    return jsonify(query("SELECT * FROM Exchange_Rates ORDER BY currency"))


# ===========================================================
# ROUTES – Debt Records
# ===========================================================

@app.route("/api/debt-records", methods=["GET"])
def get_debt_records():
    """
    Optional query params: country_id, year
    Returns records with country name, debt type, and USD equivalent.
    """
    country_id = request.args.get("country_id")
    year       = request.args.get("year")

    sql = """
        SELECT dr.debt_id, c.country_name, dt.type_name,
               dr.year, dr.amount, dr.currency,
               ROUND(dr.amount * er.rate_to_usd, 2) AS amount_usd
        FROM Debt_Records dr
        JOIN Countries      c  ON dr.country_id   = c.country_id
        JOIN Debt_Types     dt ON dr.debt_type_id = dt.debt_type_id
        JOIN Exchange_Rates er ON dr.currency     = er.currency
        WHERE 1=1
    """
    params = []
    if country_id:
        sql += " AND dr.country_id = %s"
        params.append(country_id)
    if year:
        sql += " AND dr.year = %s"
        params.append(year)

    sql += " ORDER BY dr.year DESC, c.country_name"
    return jsonify(query(sql, tuple(params)))


@app.route("/api/debt-records", methods=["POST"])
def add_debt_record():
    """
    Add a debt record.
    Body JSON: { country_id, debt_type_id, year, amount, currency }
    """
    data = request.get_json()
    required = ["country_id", "debt_type_id", "year", "amount", "currency"]
    for f in required:
        if f not in data:
            return jsonify({"error": f"Missing field: {f}"}), 400

    try:
        new_id = query(
            """INSERT INTO Debt_Records
               (country_id, debt_type_id, year, amount, currency)
               VALUES (%s, %s, %s, %s, %s)""",
            (data["country_id"], data["debt_type_id"],
             data["year"], data["amount"], data["currency"]),
            commit=True
        )
        return jsonify({"message": "Debt record added", "debt_id": new_id}), 201
    except Error as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/debt-records/<int:debt_id>", methods=["PUT"])
def update_debt_record(debt_id):
    """Update amount or currency of an existing debt record."""
    data = request.get_json()
    fields, values = [], []

    for col in ["amount", "currency", "year"]:
        if col in data:
            fields.append(f"{col} = %s")
            values.append(data[col])

    if not fields:
        return jsonify({"error": "No fields to update"}), 400

    values.append(debt_id)
    query(f"UPDATE Debt_Records SET {', '.join(fields)} WHERE debt_id = %s",
          tuple(values), commit=True)
    return jsonify({"message": "Debt record updated"})


@app.route("/api/debt-records/<int:debt_id>", methods=["DELETE"])
def delete_debt_record(debt_id):
    """Delete a debt record."""
    query("DELETE FROM Debt_Records WHERE debt_id = %s", (debt_id,), commit=True)
    return jsonify({"message": "Debt record deleted"})


# ===========================================================
# ROUTES – Reports
# ===========================================================

@app.route("/api/reports/top-countries", methods=["GET"])
def report_top_countries():
    """Top N countries by total debt in USD."""
    limit = int(request.args.get("limit", 10))
    rows = query(
        "SELECT * FROM vw_total_debt_usd LIMIT %s", (limit,)
    )
    return jsonify(rows)


@app.route("/api/reports/yearly-comparison", methods=["GET"])
def report_yearly():
    """Year-wise total debt per country."""
    return jsonify(query("SELECT * FROM vw_yearly_comparison"))


@app.route("/api/reports/debt-by-type", methods=["GET"])
def report_by_type():
    """Debt breakdown by type for all countries."""
    return jsonify(query("SELECT * FROM vw_debt_by_type"))


@app.route("/api/reports/average-debt", methods=["GET"])
def report_average_debt():
    """Average yearly debt per country in USD."""
    rows = query("""
        SELECT country_name,
               ROUND(AVG(total_usd), 2) AS avg_yearly_debt_usd
        FROM vw_debt_by_type
        GROUP BY country_name
        ORDER BY avg_yearly_debt_usd DESC
    """)
    return jsonify(rows)


@app.route("/api/reports/debt-to-gdp", methods=["GET"])
def report_debt_gdp():
    """Debt-to-GDP ratio per country per year."""
    rows = query("""
        SELECT c.country_name, dr.year,
               ROUND(SUM(dr.amount * er.rate_to_usd) / g.gdp_usd * 100, 2)
                   AS debt_to_gdp_pct
        FROM Debt_Records dr
        JOIN Countries      c  ON dr.country_id = c.country_id
        JOIN Exchange_Rates er ON dr.currency   = er.currency
        JOIN GDP            g  ON c.country_id  = g.country_id
                               AND dr.year      = g.year
        GROUP BY c.country_name, dr.year, g.gdp_usd
        ORDER BY dr.year, debt_to_gdp_pct DESC
    """)
    return jsonify(rows)


@app.route("/api/reports/country/<int:country_id>", methods=["GET"])
def report_country(country_id):
    """Full report for a single country."""
    country = query(
        "SELECT * FROM Countries WHERE country_id = %s",
        (country_id,), fetch_one=True
    )
    if not country:
        return jsonify({"error": "Country not found"}), 404

    records = query("""
        SELECT dr.year, dt.type_name, dr.amount, dr.currency,
               ROUND(dr.amount * er.rate_to_usd, 2) AS amount_usd
        FROM Debt_Records dr
        JOIN Debt_Types     dt ON dr.debt_type_id = dt.debt_type_id
        JOIN Exchange_Rates er ON dr.currency     = er.currency
        WHERE dr.country_id = %s
        ORDER BY dr.year, dt.type_name
    """, (country_id,))

    total = query("""
        SELECT ROUND(SUM(dr.amount * er.rate_to_usd), 2) AS total_debt_usd
        FROM Debt_Records dr
        JOIN Exchange_Rates er ON dr.currency = er.currency
        WHERE dr.country_id = %s
    """, (country_id,), fetch_one=True)

    return jsonify({
        "country":       country,
        "records":       records,
        "total_debt_usd": total["total_debt_usd"] if total else 0,
    })


# ===========================================================
# UTILITY ROUTES
# ===========================================================

@app.route("/api/convert", methods=["GET"])
def convert():
    """
    Convert an amount from one currency to USD.
    Query params: amount, currency
    """
    amount   = request.args.get("amount",   type=float)
    currency = request.args.get("currency", "USD")

    if amount is None:
        return jsonify({"error": "amount is required"}), 400

    result = convert_to_usd(amount, currency)
    if result is None:
        return jsonify({"error": "Currency not found"}), 404

    return jsonify({"amount": amount, "currency": currency, "usd": result})


@app.route("/api/logs", methods=["GET"])
def get_logs():
    """Return recent 50 audit log entries."""
    return jsonify(query("SELECT * FROM Debt_Log ORDER BY logged_at DESC LIMIT 50"))


@app.route("/api/alerts", methods=["GET"])
def get_alerts():
    """Return threshold alerts."""
    rows = query("""
        SELECT a.*, c.country_name
        FROM Debt_Alerts a
        JOIN Countries c ON a.country_id = c.country_id
        ORDER BY a.alerted_at DESC
    """)
    return jsonify(rows)


# ===========================================================
# Entry point
# ===========================================================

if __name__ == "__main__":
    app.run(debug=True, port=5000)
