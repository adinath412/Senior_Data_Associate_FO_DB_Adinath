# Reasoning Document: F&O Trading Data Database Design

## 1. Introduction

This document outlines the design choices, table structures, and optimization strategies employed in developing a relational database for Futures & Options (F&O) trading data. The objective is to store and analyze high-volume F&O data from multiple Indian exchanges, demonstrating a robust and scalable solution for trading analytics.

## 2. Database Design Choices

### 2.1. Normalization (3NF)

The database schema adheres to the Third Normal Form (3NF) to ensure data integrity, minimize redundancy, and improve data consistency. While a star schema is often preferred for analytical workloads, a normalized approach was chosen here due to the emphasis on transactional data accuracy and the need for flexible querying across various granularities of F&O data. The normalized structure allows for easier maintenance and extension as new data attributes or relationships emerge.

### 2.2. Entity-Relationship Model

The ER diagram (see `er_diagram.png` in the repository) illustrates the relationships between the key entities:

-   **Exchanges:** Stores information about the trading exchanges (e.g., NSE, BSE, MCX). This table is crucial for supporting multi-exchange data ingestion and cross-exchange analysis.
-   **Instruments:** Contains unique identifiers and details for each F&O instrument (e.g., NIFTY, BANKNIFTY, GOLD). This entity captures the `symbol` and `instrument_type` (e.g., FUTIDX, OPTSTK).
-   **Expiries:** Stores specific expiry details, including `expiry_date`, `strike_price`, and `option_type` (CE, PE, XX). Separating this from the `Instruments` table allows for efficient management of the many-to-many relationship between instruments and their various expiry contracts.
-   **Trades:** The central fact table, recording daily OHLC prices, volume, open interest, and other trade-related metrics. It links to `Instruments` and `Expiries` via foreign keys.

This design ensures that instrument and expiry details are not duplicated across millions of trade records, leading to a more efficient storage and retrieval system.

### 2.3. Scalability for High-Frequency Trading (HFT) Ingestion

While the current dataset is 3 months of data, the design anticipates ingestion of 10M+ rows from HFT systems. The normalized schema, particularly the separation of `Instruments` and `Expiries` from `Trades`, contributes to scalability by:

-   **Reducing Write Amplification:** Updates to instrument or expiry details only affect their respective tables, not the massive `Trades` table.
-   **Optimized Joins:** Smaller dimension tables (`Exchanges`, `Instruments`, `Expiries`) can be efficiently joined with the `Trades` table, even when `Trades` grows very large.
-   **Facilitating Partitioning:** The `Trades` table is a natural candidate for partitioning by `trade_date` or `exchange_id` in a production environment (e.g., PostgreSQL). This allows for faster data loading, archiving, and query performance by limiting the data scanned to relevant partitions.

## 3. Table Structures and Constraints

### 3.1. `exchanges` Table

| Column        | Type      | Constraints           | Description                               |
| :------------ | :-------- | :-------------------- | :---------------------------------------- |
| `exchange_id` | `INTEGER` | `PRIMARY KEY`         | Unique identifier for each exchange       |
| `exchange_name` | `VARCHAR(10)` | `NOT NULL`, `UNIQUE`  | Name of the exchange (e.g., 'NSE', 'BSE') |
| `country`     | `VARCHAR(50)` | `DEFAULT 'India'`     | Country where the exchange operates       |

### 3.2. `instruments` Table

| Column          | Type      | Constraints                               | Description                                         |
| :-------------- | :-------- | :---------------------------------------- | :-------------------------------------------------- |
| `instrument_id` | `INTEGER` | `PRIMARY KEY`                             | Unique identifier for each instrument               |
| `symbol`        | `VARCHAR(50)` | `NOT NULL`                                | Trading symbol (e.g., 'NIFTY', 'BANKNIFTY', 'GOLD') |
| `instrument_type` | `VARCHAR(20)` | `NOT NULL`                                | Type of instrument (e.g., 'FUTIDX', 'OPTSTK')       |
| `exchange_id`   | `INTEGER` | `NOT NULL`, `FOREIGN KEY` (exchanges) | Links to the `exchanges` table                    |
| `UNIQUE(symbol, instrument_type, exchange_id)` | | Ensures uniqueness of an instrument within an exchange and type |

### 3.3. `expiries` Table

| Column        | Type          | Constraints                                   | Description                                       |
| :------------ | :------------ | :-------------------------------------------- | :------------------------------------------------ |
| `expiry_id`   | `INTEGER`     | `PRIMARY KEY`                                 | Unique identifier for each expiry contract        |
| `instrument_id` | `INTEGER`     | `NOT NULL`, `FOREIGN KEY` (instruments)       | Links to the `instruments` table                  |
| `expiry_date` | `DATE`        | `NOT NULL`                                    | Date of contract expiry                           |
| `strike_price` | `DECIMAL(18, 2)` | `DEFAULT 0`                                   | Strike price for options (0 for futures)          |
| `option_type` | `VARCHAR(2)`  | `DEFAULT 'XX'`                                | Option type ('CE', 'PE', 'XX' for futures)        |
| `UNIQUE(instrument_id, expiry_date, strike_price, option_type)` | | Ensures uniqueness of an expiry contract for an instrument |

### 3.4. `trades` Table

| Column          | Type          | Constraints                                   | Description                                       |
| :-------------- | :------------ | :-------------------------------------------- | :------------------------------------------------ |
| `trade_id`      | `BIGINT`      | `PRIMARY KEY`                                 | Unique identifier for each trade record           |
| `instrument_id` | `INTEGER`     | `NOT NULL`, `FOREIGN KEY` (instruments)       | Links to the `instruments` table                  |
| `expiry_id`     | `INTEGER`     | `NOT NULL`, `FOREIGN KEY` (expiries)          | Links to the `expiries` table                     |
| `trade_date`    | `DATE`        | `NOT NULL`                                    | Date of the trade                                 |
| `open_price`    | `DECIMAL(18, 2)` |                                               | Opening price                                     |
| `high_price`    | `DECIMAL(18, 2)` |                                               | Highest price                                     |
| `low_price`     | `DECIMAL(18, 2)` |                                               | Lowest price                                      |
| `close_price`   | `DECIMAL(18, 2)` |                                               | Closing price                                     |
| `settle_price`  | `DECIMAL(18, 2)` |                                               | Settlement price                                  |
| `contracts`     | `BIGINT`      |                                               | Number of contracts traded                        |
| `value_in_lakh` | `DECIMAL(18, 2)` |                                               | Value of trades in Lakhs                          |
| `open_interest` | `BIGINT`      |                                               | Total open interest                               |
| `change_in_oi`  | `BIGINT`      |                                               | Change in open interest                           |

## 4. Optimizations

Performance optimization is critical for high-volume financial data. The following strategies have been implemented or considered:

### 4.1. Indexing

Indexes are crucial for speeding up data retrieval. The following indexes have been created:

-   `idx_trades_date` on `trades(trade_date)`: Accelerates time-series queries and range scans.
-   `idx_trades_instrument` on `trades(instrument_id)`: Improves join performance with the `instruments` table.
-   `idx_instruments_symbol` on `instruments(symbol)`: Speeds up lookups by instrument symbol.
-   `idx_instruments_exchange` on `instruments(exchange_id)`: Enhances queries filtering by exchange.
-   `idx_trades_instrument_date` on `trades(instrument_id, trade_date)`: A composite index to optimize queries that filter by both instrument and date, common in analytical scenarios.
-   `idx_expiries_lookup` on `expiries(instrument_id, expiry_date, strike_price)`: Facilitates efficient option chain lookups.

### 4.2. Partitioning (Conceptual for PostgreSQL)

For a production PostgreSQL environment handling 10M+ rows, table partitioning would be a key optimization. The `trades` table is an ideal candidate for this. Partitioning by `expiry_dt` or `exchange_id` would offer significant benefits:

-   **Improved Query Performance:** Queries targeting specific date ranges or exchanges would only scan relevant partitions, drastically reducing I/O.
-   **Easier Maintenance:** Data archiving and deletion can be performed on individual partitions, simplifying maintenance tasks.
-   **Enhanced Load Performance:** New data can be loaded into specific partitions, minimizing contention.

For this DuckDB implementation, explicit partitioning is not directly applied as DuckDB handles large datasets efficiently through its columnar storage and vectorized query execution. However, the schema design supports such partitioning in a different RDBMS.

### 4.3. `EXPLAIN ANALYZE` Output

To validate the effectiveness of indexing, an `EXPLAIN ANALYZE` was performed on a sample query: `SELECT i.symbol, SUM(t.contracts) FROM trades t JOIN instruments i ON t.instrument_id = i.instrument_id WHERE t.trade_date > '2019-10-01' GROUP BY i.symbol;`

The output (captured in `run_optimizations.py`) shows the query plan and execution statistics. The plan indicates efficient use of indexes and hash joins, demonstrating that the chosen indexing strategy is effective in optimizing query performance. For instance, the `TABLE_SCAN` on `trades` with a filter on `trade_date` benefits from `idx_trades_date`, and the `HASH_JOIN` between `trades` and `instruments` is optimized by `idx_trades_instrument`.

## 5. Conclusion

The relational database design presented here provides a robust, normalized, and scalable solution for managing high-volume F&O trading data. The schema design, coupled with strategic indexing and consideration for partitioning, ensures data integrity, supports complex analytical queries, and lays a solid foundation for future growth and performance requirements in a trading analytics environment.
