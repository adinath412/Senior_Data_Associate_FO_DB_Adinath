-- SQL DDL for F&O Trading Database

-- 1. Exchanges Table
CREATE TABLE exchanges (
    exchange_id INTEGER PRIMARY KEY,
    exchange_name VARCHAR(10) NOT NULL UNIQUE,
    country VARCHAR(50) DEFAULT 'India'
);

-- 2. Instruments Table
CREATE TABLE instruments (
    instrument_id INTEGER PRIMARY KEY,
    symbol VARCHAR(50) NOT NULL,
    instrument_type VARCHAR(20) NOT NULL, -- FUTIDX, FUTSTK, OPTIDX, OPTSTK
    exchange_id INTEGER NOT NULL,
    FOREIGN KEY (exchange_id) REFERENCES exchanges(exchange_id),
    UNIQUE(symbol, instrument_type, exchange_id)
);

-- 3. Expiries Table
CREATE TABLE expiries (
    expiry_id INTEGER PRIMARY KEY,
    instrument_id INTEGER NOT NULL,
    expiry_date DATE NOT NULL,
    strike_price DECIMAL(18, 2) DEFAULT 0,
    option_type VARCHAR(2) DEFAULT 'XX', -- XX for Futures, CE, PE for Options
    FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id),
    UNIQUE(instrument_id, expiry_date, strike_price, option_type)
);

-- 4. Trades Table (Partitioned by trade_date or exchange_id in production)
-- For DuckDB, we'll use a standard table and optimize with indexes.
CREATE TABLE trades (
    trade_id BIGINT PRIMARY KEY,
    instrument_id INTEGER NOT NULL,
    expiry_id INTEGER NOT NULL,
    trade_date DATE NOT NULL,
    open_price DECIMAL(18, 2),
    high_price DECIMAL(18, 2),
    low_price DECIMAL(18, 2),
    close_price DECIMAL(18, 2),
    settle_price DECIMAL(18, 2),
    contracts BIGINT,
    value_in_lakh DECIMAL(18, 2),
    open_interest BIGINT,
    change_in_oi BIGINT,
    FOREIGN KEY (instrument_id) REFERENCES instruments(instrument_id),
    FOREIGN KEY (expiry_id) REFERENCES expiries(expiry_id)
);

-- Initial Data for Exchanges
INSERT INTO exchanges (exchange_id, exchange_name, country) VALUES (1, 'NSE', 'India');
INSERT INTO exchanges (exchange_id, exchange_name, country) VALUES (2, 'BSE', 'India');
INSERT INTO exchanges (exchange_id, exchange_name, country) VALUES (3, 'MCX', 'India');
