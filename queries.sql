-- Advanced SQL Queries for F&O Trading Analytics

-- 1. Top 10 symbols by open interest (OI) change across exchanges
-- This query identifies the most active symbols based on the absolute change in Open Interest.
SELECT 
    i.symbol, 
    e.exchange_name,
    SUM(ABS(t.change_in_oi)) as total_oi_change
FROM trades t
JOIN instruments i ON t.instrument_id = i.instrument_id
JOIN exchanges e ON i.exchange_id = e.exchange_id
GROUP BY i.symbol, e.exchange_name
ORDER BY total_oi_change DESC
LIMIT 10;

-- 2. Volatility analysis: 7-day rolling std dev of close prices for NIFTY options
-- This query calculates the historical volatility for NIFTY options using a window function.
SELECT 
    t.trade_date,
    i.symbol,
    t.close_price,
    STDDEV(t.close_price) OVER (
        PARTITION BY i.symbol 
        ORDER BY t.trade_date 
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ) as rolling_7d_volatility
FROM trades t
JOIN instruments i ON t.instrument_id = i.instrument_id
WHERE i.symbol = 'NIFTY' AND i.instrument_type = 'OPTIDX'
ORDER BY t.trade_date DESC
LIMIT 20;

-- 3. Cross-exchange comparison: Avg settle_pr for gold futures (MCX) vs. equity index futures (NSE)
-- Note: Since the dataset only has NSE, we simulate the logic for MCX.
SELECT 
    e.exchange_name,
    i.instrument_type,
    AVG(t.settle_price) as avg_settle_price
FROM trades t
JOIN instruments i ON t.instrument_id = i.instrument_id
JOIN exchanges e ON i.exchange_id = e.exchange_id
WHERE (e.exchange_name = 'MCX' AND i.symbol = 'GOLD')
   OR (e.exchange_name = 'NSE' AND i.instrument_type = 'FUTIDX')
GROUP BY e.exchange_name, i.instrument_type;

-- 4. Option chain summary: Grouped by expiry_dt and strike_pr, calculating implied volume
-- This query provides a summary of the option chain for a specific symbol and expiry.
SELECT 
    ex.expiry_date,
    ex.strike_price,
    SUM(CASE WHEN ex.option_type = 'CE' THEN t.contracts ELSE 0 END) as call_volume,
    SUM(CASE WHEN ex.option_type = 'PE' THEN t.contracts ELSE 0 END) as put_volume,
    SUM(t.contracts) as total_volume
FROM trades t
JOIN expiries ex ON t.expiry_id = ex.expiry_id
JOIN instruments i ON t.instrument_id = i.instrument_id
WHERE i.symbol = 'NIFTY'
GROUP BY ex.expiry_date, ex.strike_price
ORDER BY ex.expiry_date, ex.strike_price
LIMIT 20;

-- 5. Performance-optimized query for max volume in last 30 days using window functions
-- This query finds the peak volume for each symbol in the last 30 days of the dataset.
WITH RecentTrades AS (
    SELECT 
        i.symbol,
        t.contracts,
        t.trade_date,
        MAX(t.contracts) OVER (PARTITION BY i.symbol) as max_symbol_volume
    FROM trades t
    JOIN instruments i ON t.instrument_id = i.instrument_id
    WHERE t.trade_date >= (SELECT MAX(trade_date) - INTERVAL 30 DAY FROM trades)
)
SELECT DISTINCT symbol, max_symbol_volume
FROM RecentTrades
ORDER BY max_symbol_volume DESC
LIMIT 10;
