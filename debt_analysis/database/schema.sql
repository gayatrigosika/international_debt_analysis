-- ============================================================
--   INTERNATIONAL DEBT ANALYSIS SYSTEM
--   Database: schema.sql
--   Description: All tables, constraints, sample data,
--                views, triggers, stored procedures
-- ============================================================

-- Use (or create) the project database
CREATE DATABASE IF NOT EXISTS debt_analysis;
USE debt_analysis;

-- ============================================================
-- TABLE 1: Countries
-- ============================================================
CREATE TABLE IF NOT EXISTS Countries (
    country_id   INT          AUTO_INCREMENT PRIMARY KEY,
    country_name VARCHAR(100) NOT NULL UNIQUE,
    region       VARCHAR(100) NOT NULL
);

-- ============================================================
-- TABLE 2: Debt_Types
-- ============================================================
CREATE TABLE IF NOT EXISTS Debt_Types (
    debt_type_id INT         AUTO_INCREMENT PRIMARY KEY,
    type_name    VARCHAR(100) NOT NULL UNIQUE
);

-- ============================================================
-- TABLE 3: Exchange_Rates
-- ============================================================
CREATE TABLE IF NOT EXISTS Exchange_Rates (
    currency    VARCHAR(10)   NOT NULL PRIMARY KEY,
    rate_to_usd DECIMAL(15,6) NOT NULL,   -- 1 unit of currency = N USD
    updated_on  DATE          NOT NULL
);

-- ============================================================
-- TABLE 4: GDP  (assumed table for debt-to-GDP ratio queries)
-- ============================================================
CREATE TABLE IF NOT EXISTS GDP (
    gdp_id     INT          AUTO_INCREMENT PRIMARY KEY,
    country_id INT          NOT NULL,
    year       YEAR         NOT NULL,
    gdp_usd    DECIMAL(20,2) NOT NULL,    -- GDP in USD billions
    UNIQUE (country_id, year),
    CONSTRAINT fk_gdp_country FOREIGN KEY (country_id)
        REFERENCES Countries(country_id) ON DELETE CASCADE
);

-- ============================================================
-- TABLE 5: Debt_Records
-- ============================================================
CREATE TABLE IF NOT EXISTS Debt_Records (
    debt_id      INT           AUTO_INCREMENT PRIMARY KEY,
    country_id   INT           NOT NULL,
    debt_type_id INT           NOT NULL,
    year         YEAR          NOT NULL,
    amount       DECIMAL(20,2) NOT NULL CHECK (amount >= 0),
    currency     VARCHAR(10)   NOT NULL,
    CONSTRAINT fk_dr_country   FOREIGN KEY (country_id)
        REFERENCES Countries(country_id)   ON DELETE CASCADE,
    CONSTRAINT fk_dr_debttype  FOREIGN KEY (debt_type_id)
        REFERENCES Debt_Types(debt_type_id) ON DELETE CASCADE,
    CONSTRAINT fk_dr_currency  FOREIGN KEY (currency)
        REFERENCES Exchange_Rates(currency) ON UPDATE CASCADE
);

-- ============================================================
-- TABLE 6: Debt_Log  (used by trigger to audit changes)
-- ============================================================
CREATE TABLE IF NOT EXISTS Debt_Log (
    log_id     INT          AUTO_INCREMENT PRIMARY KEY,
    action     VARCHAR(10)  NOT NULL,          -- INSERT / UPDATE / DELETE
    debt_id    INT,
    country_id INT,
    year       YEAR,
    old_amount DECIMAL(20,2),
    new_amount DECIMAL(20,2),
    currency   VARCHAR(10),
    logged_at  DATETIME     DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- TABLE 7: Debt_Alerts  (used by threshold trigger)
-- ============================================================
CREATE TABLE IF NOT EXISTS Debt_Alerts (
    alert_id   INT           AUTO_INCREMENT PRIMARY KEY,
    country_id INT           NOT NULL,
    debt_id    INT           NOT NULL,
    amount_usd DECIMAL(20,2) NOT NULL,
    alerted_at DATETIME      DEFAULT CURRENT_TIMESTAMP,
    message    VARCHAR(255)
);


-- ============================================================
-- SAMPLE DATA
-- ============================================================

-- Countries
INSERT INTO Countries (country_name, region) VALUES
('United States',  'North America'),
('China',          'Asia'),
('Japan',          'Asia'),
('Germany',        'Europe'),
('India',          'Asia'),
('United Kingdom', 'Europe'),
('France',         'Europe'),
('Brazil',         'South America'),
('Canada',         'North America'),
('Italy',          'Europe');

-- Debt Types
INSERT INTO Debt_Types (type_name) VALUES
('External Debt'),
('Internal Debt'),
('Government Bonds'),
('IMF Loans'),
('World Bank Loans');

-- Exchange Rates (rates as of sample date)
INSERT INTO Exchange_Rates (currency, rate_to_usd, updated_on) VALUES
('USD', 1.000000,  '2024-01-01'),
('EUR', 1.080000,  '2024-01-01'),
('GBP', 1.270000,  '2024-01-01'),
('JPY', 0.006700,  '2024-01-01'),
('INR', 0.012000,  '2024-01-01'),
('BRL', 0.200000,  '2024-01-01'),
('CAD', 0.740000,  '2024-01-01'),
('CNY', 0.140000,  '2024-01-01');

-- GDP (in USD billions)
INSERT INTO GDP (country_id, year, gdp_usd) VALUES
(1, 2021, 23000.00), (1, 2022, 25000.00), (1, 2023, 26900.00),
(2, 2021, 17700.00), (2, 2022, 17900.00), (2, 2023, 17500.00),
(3, 2021,  4940.00), (3, 2022,  4230.00), (3, 2023,  4210.00),
(4, 2021,  4260.00), (4, 2022,  4080.00), (4, 2023,  4430.00),
(5, 2021,  3180.00), (5, 2022,  3390.00), (5, 2023,  3730.00),
(6, 2021,  3130.00), (6, 2022,  3090.00), (6, 2023,  3080.00),
(7, 2021,  2960.00), (7, 2022,  2780.00), (7, 2023,  3010.00),
(8, 2021,  1610.00), (8, 2022,  1920.00), (8, 2023,  2100.00),
(9, 2021,  1988.00), (9, 2022,  2140.00), (9, 2023,  2120.00),
(10,2021,  2100.00),(10, 2022,  2050.00),(10, 2023,  2170.00);

-- Debt Records  (amount in local currency, billions)
INSERT INTO Debt_Records (country_id, debt_type_id, year, amount, currency) VALUES
-- United States
(1, 1, 2021, 22500.00, 'USD'), (1, 1, 2022, 24000.00, 'USD'), (1, 1, 2023, 26000.00, 'USD'),
(1, 2, 2021,  8000.00, 'USD'), (1, 2, 2022,  8500.00, 'USD'), (1, 2, 2023,  9000.00, 'USD'),
-- China
(2, 1, 2021, 45000.00, 'CNY'), (2, 1, 2022, 50000.00, 'CNY'), (2, 1, 2023, 52000.00, 'CNY'),
(2, 3, 2021, 10000.00, 'CNY'), (2, 3, 2022, 11000.00, 'CNY'), (2, 3, 2023, 12000.00, 'CNY'),
-- Japan
(3, 1, 2021,1200000.00,'JPY'), (3, 1, 2022,1250000.00,'JPY'), (3, 1, 2023,1290000.00,'JPY'),
(3, 2, 2021, 600000.00,'JPY'), (3, 2, 2022, 620000.00,'JPY'), (3, 2, 2023, 640000.00,'JPY'),
-- Germany
(4, 1, 2021,  2500.00, 'EUR'), (4, 1, 2022,  2600.00, 'EUR'), (4, 1, 2023,  2700.00, 'EUR'),
(4, 3, 2021,   800.00, 'EUR'), (4, 3, 2022,   850.00, 'EUR'), (4, 3, 2023,   900.00, 'EUR'),
-- India
(5, 1, 2021, 120000.00,'INR'), (5, 1, 2022, 135000.00,'INR'), (5, 1, 2023, 150000.00,'INR'),
(5, 4, 2021,  15000.00,'INR'), (5, 4, 2022,  16000.00,'INR'), (5, 4, 2023,  17000.00,'INR'),
-- United Kingdom
(6, 1, 2021,  2400.00, 'GBP'), (6, 1, 2022,  2500.00, 'GBP'), (6, 1, 2023,  2600.00, 'GBP'),
(6, 2, 2021,   900.00, 'GBP'), (6, 2, 2022,   950.00, 'GBP'), (6, 2, 2023,  1000.00, 'GBP'),
-- France
(7, 1, 2021,  2700.00, 'EUR'), (7, 1, 2022,  2800.00, 'EUR'), (7, 1, 2023,  2900.00, 'EUR'),
-- Brazil
(8, 1, 2021, 18000.00, 'BRL'), (8, 1, 2022, 20000.00, 'BRL'), (8, 1, 2023, 22000.00, 'BRL'),
(8, 5, 2021,  3000.00, 'BRL'), (8, 5, 2022,  3200.00, 'BRL'), (8, 5, 2023,  3500.00, 'BRL'),
-- Canada
(9, 1, 2021,  1800.00, 'CAD'), (9, 1, 2022,  1900.00, 'CAD'), (9, 1, 2023,  2000.00, 'CAD'),
-- Italy
(10,1, 2021,  2800.00, 'EUR'),(10, 1, 2022,  2900.00, 'EUR'),(10, 1, 2023,  3000.00, 'EUR');


-- ============================================================
-- VIEWS
-- ============================================================

-- View 1: Total debt per country in USD (all years)
CREATE OR REPLACE VIEW vw_total_debt_usd AS
SELECT
    c.country_id,
    c.country_name,
    c.region,
    SUM(dr.amount * er.rate_to_usd) AS total_debt_usd
FROM Debt_Records dr
JOIN Countries      c  ON dr.country_id   = c.country_id
JOIN Exchange_Rates er ON dr.currency     = er.currency
GROUP BY c.country_id, c.country_name, c.region
ORDER BY total_debt_usd DESC;

-- View 2: Debt breakdown by type (in USD)
CREATE OR REPLACE VIEW vw_debt_by_type AS
SELECT
    c.country_name,
    dt.type_name,
    dr.year,
    ROUND(SUM(dr.amount * er.rate_to_usd), 2) AS total_usd
FROM Debt_Records dr
JOIN Countries      c  ON dr.country_id   = c.country_id
JOIN Debt_Types     dt ON dr.debt_type_id = dt.debt_type_id
JOIN Exchange_Rates er ON dr.currency     = er.currency
GROUP BY c.country_name, dt.type_name, dr.year
ORDER BY c.country_name, dr.year;

-- View 3: Year-wise debt comparison (pivot-style)
CREATE OR REPLACE VIEW vw_yearly_comparison AS
SELECT
    c.country_name,
    dr.year,
    ROUND(SUM(dr.amount * er.rate_to_usd), 2) AS total_debt_usd
FROM Debt_Records dr
JOIN Countries      c  ON dr.country_id = c.country_id
JOIN Exchange_Rates er ON dr.currency   = er.currency
GROUP BY c.country_name, dr.year
ORDER BY dr.year, total_debt_usd DESC;


-- ============================================================
-- QUERIES
-- ============================================================

-- Q1: Top 5 countries by total debt (USD)
-- SELECT * FROM vw_total_debt_usd LIMIT 5;

-- Q2: Year-wise debt comparison
-- SELECT * FROM vw_yearly_comparison;

-- Q3: Average debt per country (USD)
-- SELECT country_name,
--        ROUND(AVG(total_usd),2) AS avg_yearly_debt_usd
-- FROM vw_debt_by_type
-- GROUP BY country_name
-- ORDER BY avg_yearly_debt_usd DESC;

-- Q4: Debt-to-GDP ratio
-- SELECT c.country_name, dr.year,
--        ROUND(SUM(dr.amount * er.rate_to_usd) / g.gdp_usd * 100, 2) AS debt_to_gdp_pct
-- FROM Debt_Records dr
-- JOIN Countries      c  ON dr.country_id = c.country_id
-- JOIN Exchange_Rates er ON dr.currency   = er.currency
-- JOIN GDP            g  ON c.country_id  = g.country_id AND dr.year = g.year
-- GROUP BY c.country_name, dr.year, g.gdp_usd
-- ORDER BY dr.year, debt_to_gdp_pct DESC;


-- ============================================================
-- TRIGGERS
-- ============================================================

DELIMITER $$

-- Trigger 1: Log every INSERT into Debt_Records
CREATE TRIGGER trg_log_insert
AFTER INSERT ON Debt_Records
FOR EACH ROW
BEGIN
    INSERT INTO Debt_Log(action, debt_id, country_id, year, old_amount, new_amount, currency)
    VALUES ('INSERT', NEW.debt_id, NEW.country_id, NEW.year, NULL, NEW.amount, NEW.currency);
END$$

-- Trigger 2: Log every UPDATE on Debt_Records
CREATE TRIGGER trg_log_update
AFTER UPDATE ON Debt_Records
FOR EACH ROW
BEGIN
    INSERT INTO Debt_Log(action, debt_id, country_id, year, old_amount, new_amount, currency)
    VALUES ('UPDATE', NEW.debt_id, NEW.country_id, NEW.year, OLD.amount, NEW.amount, NEW.currency);
END$$

-- Trigger 3: Alert when debt (converted to USD) exceeds $5 trillion
CREATE TRIGGER trg_threshold_alert
AFTER INSERT ON Debt_Records
FOR EACH ROW
BEGIN
    DECLARE v_rate    DECIMAL(15,6);
    DECLARE v_usd_amt DECIMAL(20,2);

    SELECT rate_to_usd INTO v_rate
    FROM Exchange_Rates
    WHERE currency = NEW.currency;

    SET v_usd_amt = NEW.amount * v_rate;

    IF v_usd_amt > 5000000.00 THEN   -- threshold: 5 trillion USD
        INSERT INTO Debt_Alerts(country_id, debt_id, amount_usd, message)
        VALUES (NEW.country_id, NEW.debt_id, v_usd_amt,
                CONCAT('ALERT: Debt record exceeds $5 Trillion USD threshold!'));
    END IF;
END$$

DELIMITER ;


-- ============================================================
-- STORED PROCEDURES
-- ============================================================

DELIMITER $$

-- SP 1: Add a new debt record
CREATE PROCEDURE sp_add_debt_record(
    IN p_country_id   INT,
    IN p_debt_type_id INT,
    IN p_year         YEAR,
    IN p_amount       DECIMAL(20,2),
    IN p_currency     VARCHAR(10)
)
BEGIN
    -- Validate currency exists
    IF NOT EXISTS (SELECT 1 FROM Exchange_Rates WHERE currency = p_currency) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ERROR: Currency not found in Exchange_Rates table.';
    END IF;

    INSERT INTO Debt_Records(country_id, debt_type_id, year, amount, currency)
    VALUES (p_country_id, p_debt_type_id, p_year, p_amount, p_currency);

    SELECT LAST_INSERT_ID() AS new_debt_id;
END$$


-- SP 2: Get total debt for a country in USD
CREATE PROCEDURE sp_total_debt_usd(
    IN p_country_id INT
)
BEGIN
    SELECT
        c.country_name,
        ROUND(SUM(dr.amount * er.rate_to_usd), 2) AS total_debt_usd,
        COUNT(*)                                   AS record_count
    FROM Debt_Records dr
    JOIN Countries      c  ON dr.country_id = c.country_id
    JOIN Exchange_Rates er ON dr.currency   = er.currency
    WHERE dr.country_id = p_country_id
    GROUP BY c.country_name;
END$$


-- SP 3: Yearly debt report for a country
CREATE PROCEDURE sp_yearly_report(
    IN p_country_id INT
)
BEGIN
    SELECT
        dr.year,
        dt.type_name,
        dr.amount,
        dr.currency,
        ROUND(dr.amount * er.rate_to_usd, 2) AS amount_usd
    FROM Debt_Records dr
    JOIN Debt_Types     dt ON dr.debt_type_id = dt.debt_type_id
    JOIN Exchange_Rates er ON dr.currency     = er.currency
    WHERE dr.country_id = p_country_id
    ORDER BY dr.year, dt.type_name;
END$$

DELIMITER ;
