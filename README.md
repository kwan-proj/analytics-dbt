# Travel Booking Analytics (`analytics-dbt`)

[![CI Pull Request Check](https://github.com/kwan-proj/analytics-dbt/actions/workflows/ci_pr_check.yml/badge.svg)](https://github.com/kwan-proj/analytics-dbt/actions/workflows/ci_pr_check.yml)
[![CD Production Deploy & Scheduled Run](https://github.com/kwan-proj/analytics-dbt/actions/workflows/cd_prod_schedule.yml/badge.svg)](https://github.com/kwan-proj/analytics-dbt/actions/workflows/cd_prod_schedule.yml)

A production-grade **dbt-bigquery** analytics engineering project modeling multi-currency APAC travel reservations using a **3-layer Medallion architecture** (`staging` -> `intermediate` -> `marts`), enforced YAML schema contracts, automated data quality tests, SQLFluff linting, and GitHub Actions CI/CD in BigQuery (`asia-southeast3`).

> **Live Documentation:** Browse the interactive [**dbt Docs & Lineage Graph**](https://kwan-proj.github.io/analytics-dbt/) deployed automatically via GitHub Pages.

---

## Architecture & Lineage

![dbt Lineage Graph](docs/lineage-graph.png)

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

---

## Data Models & Grain

| Layer | Model | Materialization | Grain | Optimization / Contract |
| :--- | :--- | :--- | :--- | :--- |
| **Staging** | `stg_bookings` | View | 1 row per booking | Type-casting, status normalization, net local amount |
| **Staging** | `stg_properties` | View | 1 row per property | Property metadata standardization |
| **Staging** | `stg_fx_rates` | View | 1 row per `rate_date` + `currency` | Composite key uniqueness tested |
| **Intermediate** | `int_booking_lifecycle` | View | 1 row per booking | Property + daily FX join, USD conversion, stay & lead-time metrics |
| **Mart** | `fct_bookings` | Table | 1 row per booking | Partitioned by `check_in_date`, clustered by `country_code, booking_status`, `contract: enforced` |
| **Mart** | `mart_funnel_daily` | Table | 1 row per `booking_date` + `country_code` | Partitioned by `booking_date`, clustered by `country_code`, `contract: enforced` |

---

## Key Engineering Highlights

- **BigQuery Storage Optimization & Sandbox Compatibility**
  - All seed datasets reside natively in `asia-southeast3` to avoid cross-region query conflicts.
  - Gold marts (`fct_bookings`, `mart_funnel_daily`) are materialized as **date-partitioned and clustered tables** (`CREATE OR REPLACE TABLE`), running cleanly in BigQuery Sandbox without requiring DML `MERGE` statements.
- **Enforced Model Contracts**
  - Both mart models enforce explicit column names and BigQuery data types via `contract: {enforced: true}` in [`models/marts/schema.yml`](models/marts/schema.yml), preventing silent schema drift downstream.
- **Fail-Fast Multi-Currency FX Normalization**
  - Converts local APAC reservation amounts (`THB`, `SGD`, `JPY`, `IDR`, `KRW`, `VND`, `USD`) into standardized `gross_amount_usd`, `discount_amount_usd`, and `net_amount_usd` using daily exchange rates—explicitly leaving non-USD unmatched rates `null` so `not_null` tests catch missing FX feeds instead of silently defaulting to `1.0`.
- **Comprehensive Data Quality Testing (110 Tests)**
  - **Built-in & `dbt_utils` tests**: `unique`, `not_null`, `accepted_values`, `relationships`, `unique_combination_of_columns` (`rate_date + currency`, `booking_date + country_code`), and `expression_is_true` (`check_out_date > check_in_date`).
  - **Custom generic tests**: [`assert_non_negative`](tests/generic/assert_non_negative.sql), [`assert_valid_percentage`](tests/generic/assert_valid_percentage.sql).
  - **Custom singular tests**: [`assert_net_revenue_lte_gross_revenue`](tests/assert_net_revenue_lte_gross_revenue.sql), [`assert_cancellation_status_logic`](tests/assert_cancellation_status_logic.sql).
- **SQL Linting & Automated CI/CD**
  - **PR Checks** ([`ci_pr_check.yml`](.github/workflows/ci_pr_check.yml)): Runs `sqlfluff lint models/` (BigQuery dialect + dbt templater), `dbt debug`, and `dbt build` against `analytics_dev`.
  - **Production CD & Docs** ([`cd_prod_schedule.yml`](.github/workflows/cd_prod_schedule.yml)): Runs on pushes to `main` and weekly (`cron: '0 2 * * 1'`) to execute `dbt build --target prod` and deploy static `dbt docs` to GitHub Pages.

---

## Sample Analytical Query

```sql
-- Daily APAC booking funnel & net USD revenue by destination country
select
    country_code,
    sum(total_bookings) as total_bookings,
    sum(cancelled_bookings) as cancelled_bookings,
    round(safe_divide(sum(cancelled_bookings), sum(total_bookings)), 4) as cancellation_rate,
    round(avg(avg_lead_time_days), 1) as avg_lead_time_days,
    sum(net_revenue_usd) as net_revenue_usd
from `ae-portfolio-sandbox.analytics_prod.mart_funnel_daily`
where booking_date between '2024-01-01' and '2024-01-31'
group by country_code
order by net_revenue_usd desc;
```

---

## Project Structure

```text
analytics-dbt/
├── .github/workflows/
│   ├── ci_pr_check.yml            # PR validation: SQLFluff + dbt build (dev)
│   └── cd_prod_schedule.yml       # Prod build + weekly cron + GitHub Pages docs deploy
├── docs/
│   └── lineage-graph.png          # dbt Docs DAG screenshot
├── models/
│   ├── staging/                   # Type-casting, trimming, local net amount derivation
│   ├── intermediate/              # Property + FX joins, USD conversion, stay & lead-time metrics
│   ├── marts/                     # Partitioned/clustered tables with enforced schema contracts
│   └── exposures.yml              # Downstream BI executive dashboard lineage
├── seeds/                         # Synthetic APAC bookings, properties, and daily FX rates
├── tests/                         # Custom generic and singular data quality tests
├── .sqlfluff                      # SQLFluff config (dialect = bigquery, templater = dbt)
├── dbt_project.yml                # Project configuration & seed column types
├── LICENSE                        # MIT License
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

---

## License

This project is licensed under the [MIT License](LICENSE).
