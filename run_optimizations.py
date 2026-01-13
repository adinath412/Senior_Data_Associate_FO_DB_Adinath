import duckdb

# Connect to DuckDB
con = duckdb.connect('trading_data.db')

# Apply optimizations
print("Applying optimizations...")
with open('optimizations.sql', 'r') as f:
    # Split by semicolon and execute each statement
    statements = f.read().split(';')
    for stmt in statements:
        if stmt.strip():
            con.execute(stmt)
print("Optimizations applied.")

# Run EXPLAIN ANALYZE
query = """
EXPLAIN ANALYZE 
SELECT i.symbol, SUM(t.contracts) 
FROM trades t 
JOIN instruments i ON t.instrument_id = i.instrument_id 
WHERE t.trade_date > '2019-10-01' 
GROUP BY i.symbol;
"""

print("\n--- EXPLAIN ANALYZE Output ---")
explain_output = con.execute(query).fetchall()
for row in explain_output:
    print(row[1]) # The second column contains the plan

con.close()
