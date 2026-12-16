# AML/KYC Risk Analytics & Data Quality Engine

[![CI](https://github.com/<your-username>/aml-kyc-risk-engine/actions/workflows/ci.yml/badge.svg)](https://github.com/<your-username>/aml-kyc-risk-engine/actions)

An end-to-end, reproducible analytics project that shows how a bank or fintech can **trust its KYC data** and
**turn it into explainable AML risk insight**:

- **SQL** – raw-layer schema, independent DQ cross-checks, AML screening views, reporting views
- **Python (Pandas)** – data-quality engine, transaction-monitoring scenarios, customer risk scoring, orchestration
- **Power BI** – star-schema export + ready-to-use DAX measures, report blueprint and theme

> All data is **synthetic**. Country/occupation risk ratings and every threshold are **illustrative** and must be
> calibrated to your institution's risk appetite and regulatory guidance before real-world use.

## Architecture

```mermaid
flowchart LR
    A[Synthetic KYC / Accounts / Txns<br/>with injected defects + typologies] --> B[(SQLite raw layer<br/>sql/01_schema.sql)]
    B --> C[SQL cross-checks & screening views<br/>sql/02_analytics_views.sql]
    B --> D[Pandas DQ engine<br/>20 rules, 6 dimensions]
    C -. reconciliation .-> D
    D --> E{DQ gate<br/>quarantine bad txns}
    E --> F[AML scenarios<br/>6 rules]
    D --> G[Customer risk model<br/>0-100 + tiers]
    F --> G
    G --> H[(Results tables + SQL reporting views<br/>sql/03_reporting_views.sql)]
    G --> I[Star-schema CSVs<br/>powerbi/data_export]
    I --> J[Power BI dashboard]
```

## Quick start

```bash
git clone https://github.com/<your-username>/aml-kyc-risk-engine.git
cd aml-kyc-risk-engine
pip install -r requirements.txt
make run          # or: PYTHONPATH=src python -m amlkyc.pipeline --customers 2000 --seed 42
make test
```

Outputs: `data/amlkyc.db` (SQLite) and `powerbi/data_export/*.csv`. Then follow [`powerbi/README.md`](powerbi/README.md).

## Project layout

```
sql/        01_schema · 02_analytics_views · 03_reporting_views
src/amlkyc/ config · generate_data · dq_engine · aml_rules · risk_scoring · pipeline
tests/      unit tests + end-to-end pipeline test (incl. SQL<->Pandas reconciliation)
powerbi/    README (model, DAX, pages) · theme.json · data_export/ (generated)
docs/       architecture & design notes
.github/    CI workflow
```

## Data-quality engine

20 rules across Completeness, Validity, Uniqueness, Consistency, Timeliness and Integrity. Every rule has a severity
(Critical/High/Medium/Low → weights 4/3/2/1), produces **record-level exceptions** and rolls up to a
severity-weighted score per dimension and overall. Six rules are independently recomputed in SQL and
**reconciled against Pandas on every run**. A **DQ gate** quarantines unusable transactions (duplicates, non-positive
amounts, future dates, orphan accounts) *before* AML scenarios execute.

## AML scenarios

| ID | Scenario | Typology | Logic (default) |
|----|----------|----------|-----------------|
| AML-01 | Structuring | Structuring | ≥3 cash deposits of 8k–10k within 7 days per account |
| AML-02 | Large cash | Cash intensity | Single cash txn ≥ 10k |
| AML-03 | High-risk jurisdiction wire | Geographic risk | Wire ≥10k to/from a high-risk country |
| AML-04 | Rapid pass-through | Layering | Wire-in ≥5k, ≥80% wired out within 48h |
| AML-05 | Turnover vs profile | Profile deviation | Monthly credits >3× expected and >25k |
| AML-06 | Velocity | Velocity | ≥15 txns in rolling 24h |

## Customer risk model (0–100, explainable)

| Factor | Max pts | Notes |
|--------|--------:|-------|
| Geography | 20 | Worst of nationality / residence; unknown = Medium |
| PEP | 20 | |
| Occupation | 10 | High-risk sectors (MSB, crypto, jewellery…) |
| Entity type | 5 | Corporate |
| KYC data quality | 15 | Severity-weighted DQ failures on the customer record |
| AML alerts | 30 | Each distinct scenario counted once |

Tiers: **Low** <25 · **Medium** 25–49 · **High** ≥50 · **Critical** = sanctions hit (override to 100).
Also outputs `top_drivers`, `kyc_overdue` and `rerate_flag` (current tier above risk assigned at onboarding).

## Using your own data

Replace `generate_data.generate()` with a loader that returns the same five DataFrames
(`customers, accounts, transactions, ref_country, ref_occupation`) – the rest of the pipeline is unchanged. Column
contracts are in `sql/01_schema.sql`. For SQL Server/PostgreSQL see [`docs/architecture.md`](docs/architecture.md).

## Roadmap

- Peer-group / anomaly scoring (isolation forest) alongside rules
- Alert tuning with precision/recall back-testing and threshold simulation
- Sanctions name-screening with fuzzy matching
- Incremental loads and Great Expectations / dbt integration

## License

MIT
