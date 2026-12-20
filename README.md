# Travel Booking Analytics (`analytics-dbt`)

[![CI Pull Request Check](https://github.com/kwan-proj/analytics-dbt/actions/workflows/ci_pr_check.yml/badge.svg)](https://github.com/kwan-proj/analytics-dbt/actions/workflows/ci_pr_check.yml)
[![CD Production Deploy & Scheduled Run](https://github.com/kwan-proj/analytics-dbt/actions/workflows/cd_prod_schedule.yml/badge.svg)](https://github.com/kwan-proj/analytics-dbt/actions/workflows/cd_prod_schedule.yml)

A production-grade **dbt-bigquery** analytics engineering project modeling multi-currency APAC travel reservations using a **3-layer Medallion architecture** (`staging` $\to$ `intermediate` $\to$ `marts`), enforced YAML schema contracts, automated data quality tests, SQLFluff linting, and GitHub Actions CI/CD in BigQuery (`asia-southeast3`).

---

## Architecture & Lineage

```mermaid
flowchart LR
    subgraph Seeds["Bronze: Raw Seeds (asia-southeast3)"]
        S1["bookings_raw.csv"]
        S2["properties.csv"]
        S3["fx_rates.csv"]
    end

    subgraph Staging["Silver-Raw: Staging Views"]
        V1["stg_bookings"]
        V2["stg_properties"]
        V3["stg_fx_rates"]
    end

    subgraph Intermediate["Silver: Intermediate View"]
        I1["int_booking_lifecycle"]
    end

    subgraph Marts["Gold: Partitioned & Clustered Marts"]
        M1["fct_bookings<br/>Partition: check_in_date<br/>Cluster: country_code, booking_status"]
        M2["mart_funnel_daily<br/>Partition: booking_date<br/>Cluster: country_code"]
    end

    subgraph BI["Downstream Consumption"]
        E1["Travel Executive Funnel<br/>& Revenue Dashboard"]
    end

    S1 --> V1
    S2 --> V2
    S3 --> V3
    V1 & V2 & V3 --> I1
    I1 --> M1
    M1 --> M2
    M1 & M2 --> E1
```

> **Live dbt Docs & Lineage Graph:** Once GitHub Pages is enabled, documentation is automatically published to `https://kwan-proj.github.io/analytics-dbt/`.

---

## Key Engineering Highlights

- **BigQuery Storage Optimization & Sandbox Compatibility**
  - All seed datasets reside natively in `asia-southeast3` to avoid cross-region query conflicts.
  - Gold marts (`fct_bookings`, `mart_funnel_daily`) are materialized as **date-partitioned and clustered tables** (`CREATE OR REPLACE TABLE`), running cleanly in BigQuery Sandbox without requiring DML `MERGE` statements.
- **Enforced Model Contracts**
  - Both mart models enforce explicit column names and BigQuery data types via `contract: {enforced: true}` in [`models/marts/schema.yml`](models/marts/schema.yml), preventing silent schema drift downstream.
- **Multi-Currency FX Normalization**
  - Converts local APAC reservation amounts (`THB`, `SGD`, `JPY`, `IDR`, `KRW`, `VND`, `USD`) into standardized `gross_amount_usd`, `discount_amount_usd`, and `net_amount_usd` using daily exchange rates.
- **Comprehensive Data Quality Testing**
  - **Built-in & `dbt_utils` tests**: `unique`, `not_null`, `accepted_values`, `relationships`, `unique_combination_of_columns` (`rate_date + currency`, `booking_date + country_code`), and `expression_is_true` (`check_out_date > check_in_date`).
  - **Custom generic tests**: [`assert_positive_value`](tests/generic/assert_positive_value.sql), [`assert_valid_percentage`](tests/generic/assert_valid_percentage.sql).
  - **Custom singular tests**: [`assert_net_revenue_lte_gross_revenue`](tests/assert_net_revenue_lte_gross_revenue.sql), [`assert_cancellation_status_logic`](tests/assert_cancellation_status_logic.sql).
- **SQL Linting & Automated CI/CD**
  - **PR Checks** ([`ci_pr_check.yml`](.github/workflows/ci_pr_check.yml)): Runs `sqlfluff lint models/` (BigQuery dialect + dbt templater), `dbt debug`, and `dbt build` against `analytics_dev`.
  - **Production CD & Docs** ([`cd_prod_schedule.yml`](.github/workflows/cd_prod_schedule.yml)): Runs on pushes to `main` and weekly (`cron: '0 2 * * 1'`) to execute `dbt build --target prod` and deploy static `dbt docs` to GitHub Pages.

---

## Project Structure

```text
analytics-dbt/
├── .github/workflows/
│   ├── ci_pr_check.yml            # PR validation: SQLFluff + dbt build (dev)
│   └── cd_prod_schedule.yml       # Prod build + weekly cron + GitHub Pages docs deploy
├── models/
│   ├── staging/                   # Type-casting, trimming, local net amount derivation
│   ├── intermediate/              # Property + FX joins, USD conversion, stay & lead-time metrics
│   ├── marts/                     # Partitioned/clustered tables with enforced schema contracts
│   └── exposures.yml              # Downstream BI executive dashboard lineage
├── seeds/                         # Synthetic APAC bookings, properties, and daily FX rates
├── tests/                         # Custom generic and singular data quality tests
├── .sqlfluff                      # SQLFluff config (dialect = bigquery, templater = dbt)
├── dbt_project.yml                # Project configuration & seed column types
├── packages.yml                   # dbt-labs/dbt_utils
├── profiles.example.yml           # Sample BigQuery profile template
└── requirements.txt               # Python dependencies
```

---

## Local Setup & Execution

1. **Create and activate a virtual environment (Python 3.12 recommended):**
   ```bash
   python -m venv .venv
   # Windows PowerShell
   .\.venv\Scripts\Activate.ps1
   # macOS / Linux
   source .venv/bin/activate

   pip install -r requirements.txt
   ```

2. **Configure your BigQuery dbt profile:**
   Copy [`profiles.example.yml`](profiles.example.yml) to `~/.dbt/profiles.yml` and point `project` and `keyfile` to your GCP project and service account key (`location: asia-southeast3`).

3. **Run validation and build:**
   ```bash
   dbt deps
   dbt debug
   sqlfluff lint models/
   dbt build
   ```

4. **Generate & view docs locally:**
   ```bash
   dbt docs generate
   dbt docs serve
   ```
