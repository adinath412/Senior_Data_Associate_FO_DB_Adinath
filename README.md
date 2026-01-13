# F&O Trading Data Database Design

This repository contains the design and implementation of a relational database for storing and analyzing high-volume Futures & Options (F&O) data from multiple Indian exchanges. The project addresses the requirements of a Senior Data Associate assignment, demonstrating proficiency in database modeling, SQL querying, and performance optimization for trading analytics.

## Table of Contents

- [Project Objective](#project-objective)
- [Dataset](#dataset)
- [Database Design](#database-design)
- [SQL Implementation](#sql-implementation)
- [Optimizations](#optimizations)
- [Repository Structure](#repository-structure)
- [Setup and Usage](#setup-and-usage)

## Project Objective

The primary objective was to design and implement a robust and scalable relational database to handle high-volume F&O data. This includes supporting data from various Indian exchanges (NSE, BSE, MCX) and enabling advanced analytical queries for trading insights. Key considerations included data normalization, query efficiency, and future scalability for high-frequency trading (HFT) ingestion.

## Dataset

The project utilizes the "NSE Future and Options Dataset 3M" from Kaggle, available at [http://kaggle.com/datasets/sunnysai12345/nse-future-and-options-dataset-3m](http://kaggle.com/datasets/sunnysai12345/nse-future-and-options-dataset-3m). This dataset contains over 2.5 million rows across 16 columns, including instrument details, OHLC prices, open interest, and timestamps. The schema has been extended to accommodate data from additional exchanges like BSE and MCX.

## Database Design

The database schema is designed following 3NF (Third Normal Form) principles to minimize data redundancy and improve data integrity. A star schema was avoided due to the primary focus on transactional data integrity and the need for flexible querying across various dimensions, rather than purely OLAP-style aggregations. The design prioritizes the accurate representation of F&O instruments and their daily trading activities.

### Entity-Relationship Diagram

![ER Diagram](er_diagram.png)

### Design Rationale

- **Normalization (3NF):** Ensures data integrity and reduces redundancy. For instance, instrument details are stored once in the `instruments` table, and expiry details in the `expiries` table, preventing duplication across millions of trade records.
- **Scalability for 10M+ rows HFT Ingestion:** The chosen schema, while normalized, is designed with performance in mind. Separating `instruments` and `expiries` allows for efficient lookups and reduces the size of the `trades` table, which is the largest and most frequently accessed. For high-volume ingestion, strategies like bulk inserts and partitioning (as discussed in the optimizations section) would be employed.
- **Multi-Exchange Support:** The `exchanges` table and its foreign key relationship with `instruments` allow seamless integration of data from NSE, BSE, MCX, and other exchanges without schema changes.

## SQL Implementation

The `schema.sql` file contains the DDL for creating the tables and populating the initial `exchanges` data. The `load_data.py` script demonstrates how to ingest the Kaggle CSV data into the DuckDB database, mapping the raw data to the normalized schema. The `queries.sql` file includes 5 advanced SQL queries designed to extract meaningful insights from the F&O data.

### Sample Queries and Outputs

Outputs for the following queries can be found in `query_1_output.csv` through `query_5_output.csv`.

1.  **Top 10 symbols by open interest (OI) change across exchanges:** Identifies the most active symbols based on absolute change in Open Interest.
2.  **Volatility analysis: 7-day rolling std dev of close prices for NIFTY options:** Calculates historical volatility using window functions.
3.  **Cross-exchange comparison: Avg settle_pr for gold futures (MCX) vs. equity index futures (NSE):** Compares settlement prices across different instrument types and (simulated) exchanges.
4.  **Option chain summary: Grouped by expiry_dt and strike_pr, calculating implied volume:** Provides a summary of option chain activity.
5.  **Performance-optimized query for max volume in last 30 days using indexes/window functions:** Demonstrates efficient retrieval of peak volume data.

## Optimizations

To ensure efficient query performance, especially for time-series and large-scale data analysis, several optimizations have been implemented:

- **Indexing:** Indexes have been created on frequently queried columns such as `trade_date`, `instrument_id`, `symbol`, and `exchange_id`. Composite indexes (e.g., `instrument_id, trade_date`) further accelerate specific query patterns.
- **Partitioning (Conceptual):** While not explicitly implemented in DuckDB for this assignment, for a production PostgreSQL environment, the `trades` table would be partitioned by `expiry_dt` or `exchange_id`. This strategy significantly improves query performance by reducing the amount of data scanned for time-bound or exchange-specific queries.
- **`EXPLAIN ANALYZE` Output:** The `run_optimizations.py` script includes an `EXPLAIN ANALYZE` output for a sample query, demonstrating the query plan and execution statistics after indexing. This helps in identifying bottlenecks and validating optimization effectiveness.

## Repository Structure

```
./
├── README.md
├── er_diagram.mmd
├── er_diagram.png
├── schema.sql
├── load_data.py
├── queries.sql
├── run_queries.py
├── optimizations.sql
├── run_optimizations.py
├── query_1_output.csv
├── query_2_output.csv
├── query_3_output.csv
├── query_4_output.csv
├── query_5_output.csv
└── reasoning_document.pdf
```

## Setup and Usage

1.  **Clone the repository:**
    ```bash
    git clone <repository_url>
    cd <repository_name>
    ```
2.  **Download the dataset:**
    Ensure you have the Kaggle API key configured. Then, run:
    ```bash
    kaggle datasets download -d sunnysai12345/nse-future-and-options-dataset-3m --unzip
    ```
    This will download `3mfanddo.csv` to the repository root.
3.  **Install dependencies:**
    ```bash
    pip install pandas duckdb
    ```
4.  **Create the database and load data:**
    ```bash
    python load_data.py
    ```
    This will create `trading_data.db` and populate it with the F&O data.
5.  **Run SQL queries:**
    ```bash
    python run_queries.py
    ```
    This will execute the queries in `queries.sql` and save their outputs to CSV files.
6.  **Apply optimizations and analyze performance:**
    ```bash
    python run_optimizations.py
    ```
    This script applies indexes and provides `EXPLAIN ANALYZE` output for a sample query.

