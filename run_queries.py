import duckdb
import pandas as pd

# Connect to DuckDB
con = duckdb.connect('trading_data.db')

# Read the queries
with open('queries.sql', 'r') as f:
    queries = f.read().split(';')

# Execute each query and print/save results
for i, query in enumerate(queries):
    query = query.strip()
    if not query:
        continue
    
    print(f"\n--- Executing Query {i+1} ---")
    try:
        result = con.execute(query).fetchdf()
        print(result)
        result.to_csv(f'query_{i+1}_output.csv', index=False)
    except Exception as e:
        print(f"Error executing query {i+1}: {e}")

con.close()
