
-- STAGING --

CREATE DATABASE IF NOT EXISTS ravenstack_churn 
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE ravenstack_churn;


USE ravenstack_churn;

DROP TABLE IF EXISTS stg_accounts;
CREATE TABLE stg_accounts (
    account_id VARCHAR(50),
    account_name VARCHAR(150),
    industry VARCHAR(100),
    country VARCHAR(100),
    signup_date VARCHAR(50),
    referral_source VARCHAR(100),
    plan_tier VARCHAR(50),
    seats VARCHAR(20),            
    is_trial VARCHAR(20),
    churn_flag VARCHAR(20)
);

DROP TABLE IF EXISTS stg_subscriptions;
CREATE TABLE stg_subscriptions (
    subscription_id VARCHAR(50),  
    account_id VARCHAR(50),       
    start_date VARCHAR(50),       
    end_date VARCHAR(50),         
    plan_tier VARCHAR(50),       
    seats VARCHAR(20),            
    mrr_amount VARCHAR(30),       
    arr_amount VARCHAR(30),       
    is_trial VARCHAR(20),         
    upgrade_flag VARCHAR(20),     
    downgrade_flag VARCHAR(20),   
    churn_flag VARCHAR(20),       
    billing_frequency VARCHAR(50),
    auto_renew_flag VARCHAR(20)   
);


DROP TABLE IF EXISTS stg_churn_events;
CREATE TABLE stg_churn_events (
churn_event_id VARCHAR(50),         
    account_id VARCHAR(50),             
    churn_date VARCHAR(50),             
    reason_code VARCHAR(100),           
    refund_amount_usd VARCHAR(30),      
    preceding_upgrade_flag VARCHAR(20), 
    preceding_downgrade_flag VARCHAR(20),
    is_reactivation VARCHAR(20),        
    feedback_text TEXT                  
);


DROP TABLE IF EXISTS stg_feature_usage;
CREATE TABLE stg_feature_usage (
usage_id VARCHAR(50),           
    subscription_id VARCHAR(50),    
    usage_date VARCHAR(50),         
    feature_name VARCHAR(100),      
    usage_count VARCHAR(20),        
    usage_duration_secs VARCHAR(30),
    error_count VARCHAR(20),        
    is_beta_feature VARCHAR(20)     
);

DROP TABLE IF EXISTS stg_support_tickets;
CREATE TABLE stg_support_tickets (
ticket_id VARCHAR(50),                  
    account_id VARCHAR(50),                 
    submitted_at VARCHAR(50),               
    closed_at VARCHAR(50),                  
    resolution_time_hours VARCHAR(30),      
    priority VARCHAR(50),                   
    first_response_time_minutes VARCHAR(30),
    satisfaction_score VARCHAR(20),         
    escalation_flag VARCHAR(20)             
);


use ravenstack_churn;

-- Total row count per staging table to verify data completeness--
SELECT 'stg_accounts' AS 'table', COUNT(*) AS total_filas FROM stg_accounts
UNION ALL
SELECT'stg_churn_events', COUNT(*) AS total_files from stg_churn_events
UNION ALL
SELECT 'stg_feature_usage', COUNT(*) AS total_files from stg_feature_usage
UNION ALL
SELECT 'stg_subscriptions', COUNT(*) AS total_files from stg_subscriptions
UNION ALL
SELECT 'stg_support_tickets', COUNT(*) AS total_files from stg_support_tickets;

-- Inspect date samples and key fields.--
SELECT account_id, signup_date, seats, is_trial, churn_flag
FROM stg_accounts
LIMIT 5;

SELECT subscription_id, account_id, start_date, end_date, mrr_amount, arr_amount
FROM stg_subscriptions
LIMIT 5;

SELECT churn_event_id, account_id, churn_date, reason_code, refund_amount_usd
FROM stg_churn_events
LIMIT 5;

SELECT usage_id, subscription_id, usage_date, feature_name, usage_count, error_count
FROM stg_feature_usage
LIMIT 5;

SELECT ticket_id, account_id, submitted_at, closed_at, satisfaction_score, escalation_flag
FROM stg_support_tickets
LIMIT 5;

-- Run diagnostic audit --
-- 1. KEY AUDIT: Are there duplicate IDs preventing a clean PRIMARY KEY?

SELECT account_id, Count(*) as Repetitions 
from stg_accounts
group by account_id
having count(*) > 1;

SELECT churn_event_id, Count(*) as Repetitions 
from stg_churn_events
group by churn_event_id
having count(*) > 1;

SELECT usage_id, Count(*) as Repetitions 
from stg_feature_usage
group by usage_id
having count(*) > 1;

SELECT subscription_id, Count(*) as Repetitions 
from stg_subscriptions
group by subscription_id
having count(*) > 1;

SELECT ticket_id, Count(*) as Repetitions 
from stg_support_tickets
group by ticket_id
having count(*) > 1;

-- 2. SUBSCRIPTION AUDIT: Nulls in end_date and zeros/nulls in MRR --

SELECT
    COUNT(*) AS total_filas,
    SUM(CASE WHEN TRIM(COALESCE(end_date, '')) = '' THEN 1 ELSE 0 END) AS end_date_vacia,
    SUM(CASE WHEN TRIM(COALESCE(mrr_amount, '')) = '' THEN 1 ELSE 0 END) AS mrr_vacio,
    SUM(CASE WHEN TRIM(COALESCE(mrr_amount, '')) IN ('0', '0.0', '0.00') THEN 1 ELSE 0 END) AS mrr_en_cero
FROM stg_subscriptions;

-- 3. SUPPORT AUDIT: Pending closures and null satisfaction (CSAT) --

SELECT
    COUNT(*) AS total_tickets,
    SUM(CASE WHEN TRIM(COALESCE(closed_at, '')) = '' THEN 1 ELSE 0 END) AS closed_at_vacio,
    SUM(CASE WHEN TRIM(COALESCE(satisfaction_score, '')) = '' THEN 1 ELSE 0 END) AS csat_vacio
FROM stg_support_tickets;

-- Nulls and zeros in seats (accounts) and refund_amount_usd (churn_events)

SELECT
    COUNT(*) AS total_accounts,
    SUM(CASE WHEN TRIM(COALESCE(seats, '')) = '' THEN 1 ELSE 0 END) AS seats_vacio,
    SUM(CASE WHEN TRIM(COALESCE(seats, '')) IN ('0', '0.0') THEN 1 ELSE 0 END) AS seats_cero
FROM stg_accounts;

SELECT 
COUNT(*) AS total_churns,
SUM(CASE WHEN TRIM(coalesce(refund_amount_usd, '')) = '' THEN 1 ELSE 0 END) AS refund_vacio,
SUM(CASE WHEN TRIM(coalesce(refund_amount_usd, '')) IN ('0', '0.0') THEN 1 ELSE 0 END) AS refund_zero,
SUM(CASE WHEN TRIM(COALESCE(feedback_text, ''))= '' THEN 1 ELSE 0 END) AS feedback_vacio
FROM stg_churn_events;


-- Key flags after TRIM and LOWER --


SELECT LOWER(TRIM(is_trial)) AS val, COUNT(*) AS filas
FROM stg_accounts
GROUP BY LOWER(TRIM(is_trial));

SELECT LOWER(TRIM(churn_flag)) AS val, COUNT(*) AS filas
FROM stg_accounts
GROUP BY LOWER(TRIM(churn_flag));

SELECT LOWER(TRIM(preceding_upgrade_flag)) AS val, COUNT(*) AS filas
FROM stg_churn_events
GROUP BY LOWER(TRIM(preceding_upgrade_flag));

SELECT LOWER(TRIM(preceding_downgrade_flag)) AS val, COUNT(*) AS filas
FROM stg_churn_events
GROUP BY LOWER(TRIM(preceding_downgrade_flag));

SELECT LOWER(TRIM(is_reactivation)) AS val, COUNT(*) AS filas
FROM stg_churn_events
GROUP BY LOWER(TRIM(is_reactivation));

SELECT LOWER(TRIM(is_beta_feature)) AS val, COUNT(*) AS filas
FROM stg_feature_usage
GROUP BY LOWER(TRIM(is_beta_feature));

SELECT LOWER(TRIM(is_trial)) AS val, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY LOWER(TRIM(is_trial));

SELECT LOWER(TRIM(upgrade_flag)) AS val, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY LOWER(TRIM(upgrade_flag));

SELECT LOWER(TRIM(downgrade_flag)) AS val, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY LOWER(TRIM(downgrade_flag));

SELECT LOWER(TRIM(churn_flag)) AS val, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY LOWER(TRIM(churn_flag));

SELECT LOWER(TRIM(auto_renew_flag)) AS val, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY LOWER(TRIM(auto_renew_flag));

SELECT LOWER(TRIM(escalation_flag)) AS val, COUNT(*) AS filas
FROM stg_support_tickets
GROUP BY LOWER(TRIM(escalation_flag));

-- Key Categories --


SELECT TRIM(plan_tier) AS plan_limpio, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY TRIM(plan_tier);

SELECT TRIM(billing_frequency) AS freq_limpia, COUNT(*) AS filas
FROM stg_subscriptions
GROUP BY TRIM(billing_frequency);

SELECT TRIM(feedback_text) AS feedback_limpia, COUNT(*) AS filas
FROM stg_churn_events
GROUP BY TRIM(feedback_text);

SELECT TRIM(priority) AS priority_limpia, COUNT(*) AS filas
FROM stg_support_tickets
GROUP BY TRIM(priority);

SELECT TRIM(industry) AS industry_limpia, COUNT(*) AS filas
FROM stg_accounts
GROUP BY TRIM(industry);

SELECT TRIM(country) AS country_limpia, COUNT(*) AS filas
FROM stg_accounts
GROUP BY TRIM(country);

SELECT TRIM(referral_source) AS referal_limpia, COUNT(*) AS filas
FROM stg_accounts
GROUP BY TRIM(referral_source);

-- Subscriptions: End dates before start dates (ignoring null end_dates) --
 
SELECT COUNT(*) AS suscripciones_invertidas
from stg_subscriptions
WHERE TRIM(coalesce(end_date, '')) != '' 
AND STR_TO_DATE(TRIM(end_date), '%m/%d/%Y') < STR_TO_DATE(TRIM(start_date), '%m/%d/%Y');

-- Support: Closed timestamps before opened timestamps (12h AM/PM format + double spaces) --

SELECT COUNT(*) AS tickets_invertidos
FROM stg_support_tickets
WHERE TRIM(COALESCE(closed_at, '')) != ''
  AND STR_TO_DATE(
        REPLACE(TRIM(closed_at), '  ', ' '),
        '%c/%e/%Y %h:%i:%s %p'
      ) < STR_TO_DATE(
        REPLACE(TRIM(submitted_at), '  ', ' '),
        '%c/%e/%Y %h:%i:%s %p'
      );

-- Accounts vs. churn cross-check: Churn dates before signup


SELECT COUNT(*) AS churn_antes_de_signup
FROM stg_churn_events c
INNER JOIN stg_accounts a
  ON TRIM(c.account_id) = TRIM(a.account_id)
WHERE TRIM(COALESCE(c.churn_date, '')) <> ''
  AND STR_TO_DATE(TRIM(c.churn_date), '%m/%d/%Y') < STR_TO_DATE(TRIM(a.signup_date), '%m/%d/%Y');

-- Quick audit of other dates --

SELECT TRIM(signup_date) AS muestra_signup
FROM stg_accounts
LIMIT 5;

SELECT TRIM(churn_date) AS muestra_churn
FROM stg_churn_events
LIMIT 5;

SELECT TRIM(usage_date) AS muestra_usage
FROM stg_feature_usage
LIMIT 5;

-- Stage Cleaning --

Describe stg_accounts;

SELECT signup_date
from stg_accounts
WHERE trim(coalesce(signup_date, '')) != ''
LIMIT 5;

CREATE TABLE IF NOT EXISTS clean_accounts (
  account_id        VARCHAR(50) PRIMARY KEY,
  account_name      VARCHAR(150),
  industry          VARCHAR(100),
  country           VARCHAR(100),
  signup_date       DATE,
  referral_source   VARCHAR(100),
  plan_tier         VARCHAR(50),
  seats             INT UNSIGNED,
  is_trial          TINYINT(1),
  churn_flag        TINYINT(1)
);

INSERT INTO clean_accounts
SELECT
  TRIM(account_id),
  NULLIF(TRIM(account_name), ''),
  NULLIF(TRIM(industry), ''),
  NULLIF(TRIM(country), ''),
  STR_TO_DATE(TRIM(signup_date), '%Y-%m-%d'),
  NULLIF(TRIM(referral_source), ''),
  NULLIF(TRIM(plan_tier), ''),
  CAST(NULLIF(TRIM(seats), '') AS UNSIGNED),
  CASE LOWER(TRIM(is_trial))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  CASE LOWER(TRIM(churn_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END
FROM stg_accounts;

SELECT * FROM clean_accounts;

SELECT
  (SELECT COUNT(*) FROM stg_accounts)   AS raw_rows,
  (SELECT COUNT(*) FROM clean_accounts) AS clean_rows,
  SUM(signup_date IS NULL)              AS signup_nulls,
  SUM(is_trial IS NULL)                 AS trial_nulls,
  SUM(churn_flag IS NULL)               AS churn_flag_nulls
FROM clean_accounts;


DESCRIBE stg_subscriptions;

SELECT START_DATE, END_DATE
FROM stg_subscriptions
LIMIT 5;

CREATE TABLE IF NOT EXISTS clean_subscriptions (
  subscription_id   VARCHAR(50) PRIMARY KEY,
  account_id        VARCHAR(50),
  start_date        DATE,
  end_date          DATE,
  plan_tier         VARCHAR(50),
  seats             INT UNSIGNED,
  mrr_amount        DECIMAL(10,2),
  arr_amount        DECIMAL(10,2),
  is_trial          TINYINT(1),
  upgrade_flag      TINYINT(1),
  downgrade_flag    TINYINT(1),
  churn_flag        TINYINT(1),
  billing_frequency VARCHAR(50),
  auto_renew_flag   TINYINT(1)
);

INSERT INTO clean_subscriptions
SELECT
  TRIM(subscription_id),
  NULLIF(TRIM(account_id), ''),
  CASE
    WHEN TRIM(COALESCE(start_date, '')) = '' THEN NULL
    ELSE STR_TO_DATE(TRIM(start_date), '%Y-%m-%d')
  END,
  CASE
    WHEN TRIM(COALESCE(end_date, '')) = '' THEN NULL
    ELSE STR_TO_DATE(TRIM(end_date), '%Y-%m-%d')
  END,
  NULLIF(TRIM(plan_tier), ''),
  CAST(NULLIF(TRIM(seats), '') AS UNSIGNED),
  CAST(NULLIF(TRIM(mrr_amount), '') AS DECIMAL(10,2)),
  CAST(NULLIF(TRIM(arr_amount), '') AS DECIMAL(10,2)),
  CASE LOWER(TRIM(is_trial))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  CASE LOWER(TRIM(upgrade_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  CASE LOWER(TRIM(downgrade_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  CASE LOWER(TRIM(churn_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  NULLIF(TRIM(billing_frequency), ''),
  CASE LOWER(TRIM(auto_renew_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END
FROM stg_subscriptions;

SELECT
  (SELECT COUNT(*) FROM stg_subscriptions)   AS raw_rows,
  (SELECT COUNT(*) FROM clean_subscriptions) AS clean_rows,
  SUM(start_date IS NULL)                    AS start_nulls,
  SUM(end_date IS NULL)                      AS end_nulls_open_subs,
  SUM(mrr_amount IS NULL)                    AS mrr_nulls,
  SUM(account_id NOT IN (SELECT account_id FROM clean_accounts)) AS orphan_accounts
FROM clean_subscriptions;


DESCRIBE stg_churn_events;

SELECT *
FROM stg_churn_events
LIMIT 5;

CREATE TABLE IF NOT EXISTS clean_churn_events (
  churn_event_id           VARCHAR(50) PRIMARY KEY,
  account_id               VARCHAR(50),
  churn_date               DATE,
  reason_code              VARCHAR(100),
  refund_amount_usd        DECIMAL(10,2),
  preceding_upgrade_flag   TINYINT,
  preceding_downgrade_flag TINYINT,
  is_reactivation          TINYINT,
  feedback_text            TEXT
);

INSERT INTO clean_churn_events
SELECT
  TRIM(churn_event_id),
  NULLIF(TRIM(account_id), ''),
  CASE
    WHEN TRIM(COALESCE(churn_date, '')) = '' THEN NULL
    ELSE STR_TO_DATE(TRIM(churn_date), '%Y-%m-%d')
  END,
  NULLIF(TRIM(reason_code), ''),
  CAST(NULLIF(TRIM(refund_amount_usd), '') AS DECIMAL(10,2)),
  CASE LOWER(TRIM(preceding_upgrade_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  CASE LOWER(TRIM(preceding_downgrade_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  CASE LOWER(TRIM(is_reactivation))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END,
  NULLIF(TRIM(feedback_text), '')
FROM stg_churn_events;

SELECT
  (SELECT COUNT(*) FROM stg_churn_events)   AS raw_rows,
  (SELECT COUNT(*) FROM clean_churn_events) AS clean_rows,
  SUM(churn_date IS NULL)                  AS churn_date_nulls,
  SUM(refund_amount_usd IS NULL)           AS refund_nulls,
  SUM(feedback_text IS NULL)               AS feedback_nulls,
  SUM(account_id NOT IN (SELECT account_id FROM clean_accounts)) AS orphan_accounts
FROM clean_churn_events;

DESCRIBE stg_support_tickets;

SELECT *
FROM stg_support_tickets
LIMIT 5;

CREATE TABLE IF NOT EXISTS clean_support_tickets (
  ticket_id                     VARCHAR(50) PRIMARY KEY,
  account_id                    VARCHAR(50),
  submitted_at                  DATE,
  closed_at                     DATETIME,
  resolution_time_hours         INT UNSIGNED,
  priority                      VARCHAR(50),
  first_response_time_minutes   INT UNSIGNED,
  satisfaction_score            TINYINT UNSIGNED,
  escalation_flag               TINYINT
);


INSERT INTO clean_support_tickets
SELECT
  TRIM(ticket_id),
  NULLIF(TRIM(account_id), ''),
  CASE
    WHEN TRIM(COALESCE(submitted_at, '')) = '' THEN NULL
    WHEN INSTR(TRIM(submitted_at), ' ') > 0
      THEN DATE(STR_TO_DATE(REGEXP_REPLACE(TRIM(submitted_at), ' +', ' '), '%c/%e/%Y %H:%i'))
    ELSE STR_TO_DATE(TRIM(submitted_at), '%c/%e/%Y')
  END,
  CASE
    WHEN TRIM(COALESCE(closed_at, '')) = '' THEN NULL
    WHEN TRIM(closed_at) REGEXP ':[0-9]+:'
      THEN STR_TO_DATE(REGEXP_REPLACE(TRIM(closed_at), ' +', ' '), '%c/%e/%Y %H:%i:%s')
    WHEN INSTR(TRIM(closed_at), ' ') > 0
      THEN STR_TO_DATE(REGEXP_REPLACE(TRIM(closed_at), ' +', ' '), '%c/%e/%Y %H:%i')
    ELSE STR_TO_DATE(TRIM(closed_at), '%c/%e/%Y')
  END,
  CAST(NULLIF(TRIM(resolution_time_hours), '') AS UNSIGNED),
  NULLIF(LOWER(TRIM(priority)), ''),
  CAST(NULLIF(TRIM(first_response_time_minutes), '') AS UNSIGNED),
  CAST(NULLIF(TRIM(satisfaction_score), '') AS UNSIGNED),
  CASE LOWER(TRIM(escalation_flag))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END
FROM stg_support_tickets;

SELECT
  (SELECT COUNT(*) FROM stg_support_tickets)   AS raw_rows,
  (SELECT COUNT(*) FROM clean_support_tickets) AS clean_rows,
  SUM(submitted_at IS NULL)                    AS submitted_nulls,
  SUM(closed_at IS NULL)                       AS closed_nulls,
  SUM(satisfaction_score IS NULL)              AS csat_nulls,
  SUM(escalation_flag IS NULL)                 AS escalation_nulls,
  SUM(account_id NOT IN (SELECT account_id FROM clean_accounts)) AS orphan_accounts
FROM clean_support_tickets;

DESCRIBE stg_feature_usage;

SELECT *
FROM stg_feature_usage
LIMIT 5;

CREATE TABLE IF NOT EXISTS clean_feature_usage (
  usage_id             VARCHAR(50) PRIMARY KEY,
  subscription_id      VARCHAR(50),
  usage_date           DATE,
  feature_name         VARCHAR(100),
  usage_count          INT UNSIGNED,
  usage_duration_secs  INT UNSIGNED,
  error_count          INT UNSIGNED,
  is_beta_feature      TINYINT
);

INSERT INTO clean_feature_usage
SELECT
  TRIM(usage_id),
  NULLIF(TRIM(subscription_id), ''),
  CASE
    WHEN TRIM(COALESCE(usage_date, '')) = '' THEN NULL
    ELSE STR_TO_DATE(TRIM(usage_date), '%Y-%m-%d')
  END,
  NULLIF(TRIM(feature_name), ''),
  CAST(NULLIF(TRIM(usage_count), '') AS UNSIGNED),
  CAST(NULLIF(TRIM(usage_duration_secs), '') AS UNSIGNED),
  CAST(NULLIF(TRIM(error_count), '') AS UNSIGNED),
  CASE LOWER(TRIM(is_beta_feature))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END
FROM stg_feature_usage;

SELECT *
FROM stg_feature_usage
WHERE TRIM(usage_id) = 'U-8128da';

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT TRIM(usage_id)) AS unique_ids
FROM stg_feature_usage;



DROP TABLE IF EXISTS clean_feature_usage;

CREATE TABLE clean_feature_usage (
  usage_row_id         BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  usage_id             VARCHAR(50) NOT NULL,
  subscription_id      VARCHAR(50),
  usage_date           DATE,
  feature_name         VARCHAR(100),
  usage_count          INT UNSIGNED,
  usage_duration_secs  INT UNSIGNED,
  error_count          INT UNSIGNED,
  is_beta_feature      TINYINT,
  KEY idx_usage_id (usage_id),
  KEY idx_subscription_id (subscription_id)
);

INSERT INTO clean_feature_usage (
  usage_id,
  subscription_id,
  usage_date,
  feature_name,
  usage_count,
  usage_duration_secs,
  error_count,
  is_beta_feature
)
SELECT
  TRIM(usage_id),
  NULLIF(TRIM(subscription_id), ''),
  CASE
    WHEN TRIM(COALESCE(usage_date, '')) = '' THEN NULL
    ELSE STR_TO_DATE(TRIM(usage_date), '%Y-%m-%d')
  END,
  NULLIF(TRIM(feature_name), ''),
  CAST(NULLIF(TRIM(usage_count), '') AS UNSIGNED),
  CAST(NULLIF(TRIM(usage_duration_secs), '') AS UNSIGNED),
  CAST(NULLIF(TRIM(error_count), '') AS UNSIGNED),
  CASE LOWER(TRIM(is_beta_feature))
    WHEN 'true' THEN 1 WHEN '1' THEN 1
    WHEN 'false' THEN 0 WHEN '0' THEN 0
    ELSE NULL
  END
FROM stg_feature_usage;

SELECT
  (SELECT COUNT(*) FROM stg_feature_usage)          AS raw_rows,
  (SELECT COUNT(*) FROM clean_feature_usage)        AS clean_rows,
  (SELECT COUNT(DISTINCT TRIM(usage_id)) FROM stg_feature_usage) AS distinct_stg_usage_ids,
  SUM(usage_date IS NULL)                           AS usage_date_nulls,
  SUM(usage_count IS NULL)                          AS usage_nulls,
  SUM(is_beta_feature IS NULL)                      AS beta_nulls,
  SUM(subscription_id NOT IN (SELECT subscription_id FROM clean_subscriptions)) AS orphan_subscriptions
FROM clean_feature_usage;

-- Reconciliacion Global --

SELECT 'accounts'       AS tbl, (SELECT COUNT(*) FROM stg_accounts) AS stg_cnt, (SELECT COUNT(*) FROM clean_accounts) AS clean_cnt
UNION ALL
SELECT 'subscriptions', (SELECT COUNT(*) FROM stg_subscriptions), (SELECT COUNT(*) FROM clean_subscriptions)
UNION ALL
SELECT 'churn_events',  (SELECT COUNT(*) FROM stg_churn_events),  (SELECT COUNT(*) FROM clean_churn_events)
UNION ALL
SELECT 'tickets',       (SELECT COUNT(*) FROM stg_support_tickets), (SELECT COUNT(*) FROM clean_support_tickets)
UNION ALL
SELECT 'feature_usage', (SELECT COUNT(*) FROM stg_feature_usage), (SELECT COUNT(*) FROM clean_feature_usage);


-- QUERIES --

-- A. General overview of accounts, subscriptions, and churn --


SELECT
  (SELECT COUNT(*) FROM clean_accounts) AS total_accounts,
  (SELECT COUNT(DISTINCT account_id) FROM clean_churn_events) AS churned_accounts,
  (SELECT COUNT(*) FROM clean_churn_events) AS total_churn_events,
  (SELECT ROUND(COALESCE(SUM(refund_amount_usd), 0), 2) FROM clean_churn_events) AS total_refunds_usd,
  ROUND(
  (SELECT COUNT(DISTINCT account_id) FROM clean_churn_events) * 100.0 / 
  NULLIF((SELECT COUNT(*) FROM clean_accounts), 0), 
2) AS churn_rate_pct;


-- Query B — Churn and refunds by reason (financial diagnosis) --


SELECT
  COALESCE(reason_code, 'sin_dato') AS reason_code,
  COUNT(*) AS churn_events,
  ROUND(COALESCE(SUM(refund_amount_usd), 0), 2) AS refunds_usd,
  ROUND(AVG(preceding_downgrade_flag) * 100, 1) AS pct_prev_downgrade,
  ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total_churn
FROM clean_churn_events
GROUP BY COALESCE(reason_code, 'sin_dato')
ORDER BY churn_events DESC;

-- Query C — Support: CSAT and escalations (human friction) --
 
SELECT
  COALESCE(priority, 'sin_dato') AS priority,
  COUNT(*) AS tickets,
  ROUND(AVG(resolution_time_hours), 1) AS avg_resolution_hrs,
  ROUND(AVG(satisfaction_score), 2) AS avg_csat,
  ROUND(AVG(escalation_flag) * 100, 1) AS pct_escalated
FROM clean_support_tickets
GROUP BY COALESCE(priority, 'sin_dato')
ORDER BY tickets DESC;


-- Query D — Usage and error rate by feature (technical friction) --

SELECT
  COALESCE(feature_name, 'sin_dato') AS feature_name,
  COUNT(*) AS telemetry_rows,
  SUM(COALESCE(usage_count, 0)) AS total_uses,
  SUM(COALESCE(error_count, 0)) AS total_errors,
  ROUND(SUM(COALESCE(error_count, 0)) / NULLIF(SUM(COALESCE(usage_count, 0)), 0) * 100, 2) AS error_rate_pct
FROM clean_feature_usage
GROUP BY COALESCE(feature_name, 'sin_dato')
ORDER BY total_errors DESC, error_rate_pct DESC
LIMIT 10;



-- Cross-validation (duplicate accounts and subscription consistency) --


USE ravenstack_churn;

WITH churn_por_cuenta AS (
  SELECT
    account_id,
    COUNT(*) AS eventos_churn,
    SUM(COALESCE(is_reactivation, 0)) AS reactivaciones,
    ROUND(SUM(COALESCE(refund_amount_usd, 0)), 2) AS reembolsos_usd
  FROM clean_churn_events
  GROUP BY account_id
),
subs_por_cuenta AS (
  SELECT
    account_id,
    MAX(COALESCE(churn_flag, 0)) AS sub_churn_flag,
    COUNT(*) AS total_subs
  FROM clean_subscriptions
  GROUP BY account_id
)
SELECT
  COUNT(*) AS cuentas_en_churn_events,
  SUM(CASE WHEN c.eventos_churn > 1 THEN 1 ELSE 0 END) AS cuentas_con_mas_de_1_evento,
  SUM(CASE WHEN COALESCE(s.sub_churn_flag, 0) = 1 THEN 1 ELSE 0 END) AS coinciden_con_sub_churn_flag,
  SUM(CASE WHEN COALESCE(s.sub_churn_flag, 0) = 0 THEN 1 ELSE 0 END) AS discrepancia_con_sub_churn_flag
FROM churn_por_cuenta c
LEFT JOIN subs_por_cuenta s
  ON c.account_id = s.account_id;


