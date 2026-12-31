# RavenStack — End-to-End SaaS Churn & BI Portfolio Project

MySQL ETL pipeline (`stg_*` → `clean_*`), data integrity auditing, Power BI star-schema modeling, and churn/retention diagnostics built on the synthetic **RavenStack** SaaS dataset.

## Executive Summary
- **Scope & recurrence:** 352 of 500 accounts show churn (**70.40%**), with **600 churn events** (175 accounts with >1 event) and **$8,652.25** in refunds.
- **Timing & drivers:** Churn and refunds peak in **December** (**133 events**, **$2,504.14**), led by `features` (**114 events**, **$1,905.90**), `budget` (**104**), and `support` (**104**).
- **Concentration:** **Pro** leads by tier (**225** events) and the **US** leads geographically (**350** events vs. **77** in the UK).

## Business Impact & Recommendations
- **Year-end retention & refunds:** Audit Q4/December renewal, billing, and refund-approval flows; run save plays in October–November.
- **Product & support priorities:** Pair `features` churn tags with onboarding/usage cohorts and review SLA bottlenecks on high-friction tickets.
- **Segment motions:** Focus initial experiments on **US** cohorts, add mid-cycle check-ins/downgrade options for **Pro**, and review **Enterprise** exits with CS.
- **Data governance:** Reconcile the **125-account** discrepancy (`churn_events` vs. `subscriptions.churn_flag`) and add monthly account/MRR snapshots.

## Dashboard Views
Global slicers (`plan_tier`, `industry`, `country`) are synchronized across `Executive Churn` and `Segments & Drivers`; use **Clear all slicers** to reset both pages.

- **Executive Churn:** ![Executive Churn](power_bi/01_executive_churn.png)
- **Segments & Drivers:** ![Segments & Drivers](power_bi/02_segments_drivers.png)
- **QA Sanity:** ![QA Sanity](power_bi/03_qa_sanidad.png)

## Architecture & Engineering Decisions
- **Clean layer & reconciliation:** Standardized dates, booleans, and nulls; reconciled row counts and foreign keys across `stg_*` and `clean_*`.
- **Telemetry key collision fix:** Resolved `usage_id` collisions in `clean_feature_usage` (25,000 rows vs. 24,979 unique IDs) by introducing `usage_row_id` as a surrogate key and relying on `SUM` aggregations instead of `DISTINCTCOUNT(usage_id)` for event counts.
- **Current status:** SQL ETL, diagnostic queries (A–D), cross-table reconciliation, Power BI star-schema QA, and two-page dashboard (`Executive Churn` + `Segments & Drivers`) completed; ready for final publication.

## Power BI Semantic Model & QA Adjustments
- **Star schema & measures:** `cleaned_accounts` as the core dimension, `DimDate` for temporal slicing (sorted by `MonthNumber`), technical IDs/flags hidden in Report view, and centralized DAX logic in `_Measures`.
- **Grain-safe Churn Rate (`70.40%` global):** Switched from event-based division (which exceeded 100% against unique accounts) to unique churned accounts (`DISTINCTCOUNT(account_id)`) over `Total Accounts`.
- **Refunds formatting (`$8,652.25`):** Enforced fixed 2-decimal currency formatting to eliminate floating-point artifacts.
- **Temporal isolation for MRR (`$11.34M`):** Kept `Total MRR` out of churn-month tables (using dedicated cards/breakdowns or explicit date-context measures) to avoid misattributing revenue to churn dates.
- **Stock metric note:** `Total Accounts` (`500`) remains constant across churn months because no historical monthly account snapshots exist in the dataset.

## Key Findings (Queries A–D)
- **Retention & recurrence:** 352 of 500 accounts show churn (**70.4%**), compared with **600 churn events** and **$8,652.25** in refunds—indicating repeat events or reactivations per account.
- **Churn drivers & refunds:** `features` leads in volume (**114 events, 19.0%**) and refunds (**$1,905.90**), followed by `unknown` (**$1,742.39** across 95 events), with a relatively even spread across categories (15.2%–19.0%).
- **Prior downgrade signal:** `competitor` (**13.0%**) and `support` (**12.5%**) show higher `preceding_downgrade_flag` rates than `pricing` (**4.4%**).
- **Support uniformity:** All 2,000 tickets are evenly distributed across `urgent` (514), `high` (510), `medium` (491), and `low` (485), with similar resolution times (~34.6–37.0 h), CSAT (~3.93–4.02), and escalation rates (~4.5%–5.1%).
- **Telemetry spread:** Top-10 features by error volume sit between **5.81% and 6.56%** error rate (`feature_4` with 418 errors and `feature_26` with 417).

## Cross-Table Reconciliation (`churn_events` vs. `subscriptions`)
- **Accounts in `churn_events`:** 352 (175 accounts have more than 1 churn event, driving the 600 total events).
- **Flag alignment:** 227 accounts match `subscriptions.churn_flag = 1`, while **125 accounts (35.5%) show a discrepancy** (`churn_flag = 0`).
- **Modeling decision:** Treat `clean_churn_events` as the canonical source for churn event counts/refunds and document the flag mismatch rather than silently dropping rows.

## Limitations & Methodological Rigor
- **Synthetic data:** Uniformity across support tiers and feature telemetry is reported as-is rather than framed as an operational outage.
- **Correlation ≠ causation:** Current cross-checks do not establish causality without validating event ordering relative to `churn_date`.
- **Snapshot boundary:** Monthly churn views reflect event dates rather than point-in-time account balances.

---
<!-- Original dataset documentation and credit to River @ Rivalytics follow below -->








\# RavenStack: Synthetic SaaS Dataset (Multi-Table)



\*\*Author:\*\* River @ Rivalytics  

\*\*Credit Requirement:\*\* You may use or remix this dataset for educational or portfolio purposes, but please credit the original author.  

\*\*Blog:\*\* \[Building a Dataset Generator App Journey](https://rivalytics.medium.com)  

\*\*License:\*\* MIT-like (fully synthetic, no PII)  

\*\*Refresh Interval:\*\* Monthly  

\*\*Complexity:\*\* Capstone-level (multi-table, event-driven, time-sensitive)  

\*\*Data Format:\*\* CSV  

\*\*Row Volume:\*\*

\- accounts – 500

\- subscriptions – 5,000

\- feature\_usage – 25,000

\- support\_tickets – 2,000

\- churn\_events – 600



---



\## Scenario



You're investigating RavenStack, a stealth-mode SaaS startup delivering AI-driven team tools. The product was secretly piloted with coding bootcamp graduates, and every sign-up, feature use, support ticket, and churn was captured. Now, you're tasked with discovering what drove conversions, support load, and churn patterns before their public launch.



---



\## How This Dataset Was Generated



\- Scripted in Python using pandas, numpy, and uuid

\- Temporal logic: Validated date ranges (e.g., signup ≤ subscription ≤ churn)

\- Statistical realism: Exponential and Poisson distributions for seats, usage, and durations

\- Primary \& foreign keys: All tables link properly; no orphans

\- Edge cases: Mid-cycle plan changes, null fields, reactivations, duplicate referrals, beta feature spikes

\- Nulls included: Satisfaction scores, feature usage, churn feedback

\- Fully synthetic: All names, domains, feedback, and data are generated



---



\## Table Relationships



accounts (PK: account\_id)

│

├── subscriptions (FK → accounts.account\_id)

│ └── feature\_usage (FK → subscriptions.subscription\_id)

│

├── support\_tickets (FK → accounts.account\_id)

└── churn\_events (FK → accounts.account\_id)



pgsql

Copy

Edit



All account\_id and subscription\_id links are referentially complete.



---



\## Table Schemas



\### accounts.csv

| Column         | Type       | Description                                |

|----------------|------------|--------------------------------------------|

| account\_id     | ID         | Unique customer (primary key)              |

| account\_name   | string     | Fictional company name                     |

| industry       | categorical| SaaS vertical (e.g., DevTools, EdTech)     |

| country        | string     | ISO-2 country code                         |

| signup\_date    | date       | Account creation date                      |

| referral\_source| categorical| organic, ads, event, partner, other        |

| plan\_tier      | categorical| Initial plan (Basic, Pro, Enterprise)      |

| seats          | integer    | Licensed user count                        |

| is\_trial       | boolean    | Currently trialing                         |

| churn\_flag     | boolean    | Churned at any point                       |



\### subscriptions.csv

| Column           | Type       | Description                            |

|------------------|------------|----------------------------------------|

| subscription\_id  | ID         | Unique subscription (primary key)      |

| account\_id       | ID (FK)    | Links to accounts.account\_id           |

| start\_date       | date       | Subscription start                     |

| end\_date         | date       | Nullable for active plans              |

| plan\_tier        | categorical| Plan at time of billing                |

| seats            | integer    | Licensed seats                         |

| mrr\_amount       | currency   | Monthly revenue                        |

| arr\_amount       | currency   | Annual revenue                         |

| is\_trial         | boolean    | Trial status                           |

| upgrade\_flag     | boolean    | Plan upgraded mid-cycle                |

| downgrade\_flag   | boolean    | Plan downgraded mid-cycle              |

| churn\_flag       | boolean    | True if ended                          |

| billing\_frequency| categorical| monthly or annual                      |

| auto\_renew\_flag  | boolean    | 80% true                               |



\### feature\_usage.csv

| Column           | Type       | Description                            |

|------------------|------------|----------------------------------------|

| usage\_id         | ID         | Unique usage event                     |

| subscription\_id  | ID (FK)    | Links to subscriptions.subscription\_id |

| usage\_date       | date       | Date of usage                          |

| feature\_name     | categorical| From pool of 40 SaaS features          |

| usage\_count      | integer    | Event frequency                        |

| usage\_duration\_secs | integer | Time spent                             |

| error\_count      | integer    | Logged errors                          |

| is\_beta\_feature  | boolean    | 10% flagged as beta                    |



\### support\_tickets.csv

| Column                  | Type       | Description                          |

|-------------------------|------------|--------------------------------------|

| ticket\_id               | ID         | Unique ticket                        |

| account\_id              | ID (FK)    | Links to accounts.account\_id         |

| submitted\_at            | datetime   | Time opened                          |

| closed\_at               | datetime   | Time resolved                        |

| resolution\_time\_hours   | float      | Duration                             |

| priority                | categorical| low, medium, high, urgent            |

| first\_response\_time\_minutes | integer| Minutes to first response            |

| satisfaction\_score      | integer    | 1–5 (null = no response)             |

| escalation\_flag         | boolean    | True if escalated                    |



\### churn\_events.csv

| Column              | Type       | Description                           |

|---------------------|------------|---------------------------------------|

| churn\_event\_id      | ID         | Unique churn instance                 |

| account\_id          | ID (FK)    | Links to accounts.account\_id          |

| churn\_date          | date       | When account left                     |

| reason\_code         | categorical| pricing, support, features, etc.      |

| refund\_amount\_usd   | currency   | $0 default, 25% have credit/refund    |

| preceding\_upgrade\_flag| boolean | Had upgrade within 90 days             |

| preceding\_downgrade\_flag| boolean| Had downgrade within 90 days          |

| is\_reactivation     | boolean    | 10% were previously churned           |

| feedback\_text       | string     | Optional customer comment             |



---



\## Suggested Projects



\- Churn prediction using subscriptions + support data

\- Feature adoption tracking during beta phases

\- Support workload forecasting

\- Revenue cohort analysis by referral channel

\- Plan tier upgrade funnel by industry

\- Latency analysis by seat count and plan tier



---



\## Licensing



This dataset is fully synthetic and distributed under a permissive MIT-like license.  

You may use or remix it for learning, research, or portfolio purposes, but \*\*you must credit the dataset author: River @ Rivalytics.\*\*





