-- Performance Optimizations for F&O Trading Database

-- 1. Indexing for time-series and symbol-based queries
CREATE INDEX idx_trades_date ON trades(trade_date);
CREATE INDEX idx_trades_instrument ON trades(instrument_id);
CREATE INDEX idx_instruments_symbol ON instruments(symbol);
CREATE INDEX idx_instruments_exchange ON instruments(exchange_id);

-- 2. Composite index for common query patterns (e.g., symbol + date)
CREATE INDEX idx_trades_instrument_date ON trades(instrument_id, trade_date);

-- 3. Index on expiries for option chain lookups
CREATE INDEX idx_expiries_lookup ON expiries(instrument_id, expiry_date, strike_price);

-- 4. Explain Analyze for a complex query
-- We'll run this in the Python script to capture output.
-- EXPLAIN ANALYZE 
-- SELECT i.symbol, SUM(t.contracts) 
-- FROM trades t 
-- JOIN instruments i ON t.instrument_id = i.instrument_id 
-- WHERE t.trade_date > '2019-10-01' 
-- GROUP BY i.symbol;
