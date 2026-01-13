import pandas as pd
import duckdb
import os
from datetime import datetime

# Connect to DuckDB
con = duckdb.connect('trading_data.db')

# Read the schema
with open('schema.sql', 'r') as f:
    con.execute(f.read())

print("Schema created successfully.")

# Load the CSV data
csv_path = '3mfanddo.csv'
print(f"Loading data from {csv_path}...")

# Read CSV in chunks to handle memory efficiently
chunk_size = 500000
chunks = pd.read_csv(csv_path, chunksize=chunk_size)

# Process data and populate tables
# 1. Populate Instruments and Expiries first to get IDs
# For simplicity in this assignment, we'll extract unique combinations

all_data = []
for chunk in chunks:
    # Clean column names
    chunk.columns = [c.strip().upper() for c in chunk.columns]
    
    # Date conversion
    chunk['EXPIRY_DT'] = pd.to_datetime(chunk['EXPIRY_DT'], format='%d-%b-%Y').dt.date
    chunk['TIMESTAMP'] = pd.to_datetime(chunk['TIMESTAMP'], format='%d-%b-%Y').dt.date
    
    all_data.append(chunk)

df = pd.concat(all_data)
print(f"Total rows loaded: {len(df)}")

# 1. Instruments
instruments_df = df[['SYMBOL', 'INSTRUMENT']].drop_duplicates().reset_index(drop=True)
instruments_df['exchange_id'] = 1 # All NSE for now
instruments_df['instrument_id'] = instruments_df.index + 1

# Insert into DuckDB
con.execute("INSERT INTO instruments (instrument_id, symbol, instrument_type, exchange_id) SELECT instrument_id, SYMBOL, INSTRUMENT, exchange_id FROM instruments_df")

# 2. Expiries
expiries_df = df[['SYMBOL', 'INSTRUMENT', 'EXPIRY_DT', 'STRIKE_PR', 'OPTION_TYP']].drop_duplicates().reset_index(drop=True)
# Merge with instruments to get instrument_id
expiries_df = expiries_df.merge(instruments_df, on=['SYMBOL', 'INSTRUMENT'])
expiries_df['expiry_id'] = expiries_df.index + 1

# Insert into DuckDB
con.execute("INSERT INTO expiries (expiry_id, instrument_id, expiry_date, strike_price, option_type) SELECT expiry_id, instrument_id, EXPIRY_DT, STRIKE_PR, OPTION_TYP FROM expiries_df")

# 3. Trades
trades_df = df.merge(instruments_df, on=['SYMBOL', 'INSTRUMENT'])
trades_df = trades_df.merge(expiries_df, on=['instrument_id', 'EXPIRY_DT', 'STRIKE_PR', 'OPTION_TYP'])

# Map columns to schema
trades_to_insert = trades_df[[
    'instrument_id', 'expiry_id', 'TIMESTAMP', 'OPEN', 'HIGH', 'LOW', 'CLOSE', 
    'SETTLE_PR', 'CONTRACTS', 'VAL_INLAKH', 'OPEN_INT', 'CHG_IN_OI'
]].copy()
trades_to_insert['trade_id'] = trades_to_insert.index + 1

# Insert into DuckDB
con.execute("""
    INSERT INTO trades (
        trade_id, instrument_id, expiry_id, trade_date, open_price, high_price, 
        low_price, close_price, settle_price, contracts, value_in_lakh, 
        open_interest, change_in_oi
    ) 
    SELECT trade_id, instrument_id, expiry_id, TIMESTAMP, OPEN, HIGH, LOW, CLOSE, 
           SETTLE_PR, CONTRACTS, VAL_INLAKH, OPEN_INT, CHG_IN_OI 
    FROM trades_to_insert
""")

print("Data loaded successfully.")
con.close()
