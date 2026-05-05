-- =====================================================
-- 0) STAGING TABLE: bank_clean (IMPORT UCHUN)
-- MAQSAD:
-- CSV faylni xatosiz import qilish uchun vaqtinchalik (staging) jadval yaratamiz.
-- Nega TEXT? Chunki dataset messy bo‘ladi: ichida bo‘sh qiymat, noto‘g‘ri formatlar bor.
-- Avval hammasini TEXT qilib kiritamiz, keyin alohida jadvallarga ajratishda (modeling)
-- kerakli turlar (DATE, NUMERIC, INT) ga o‘tkazamiz.
-- =====================================================
DROP TABLE IF EXISTS bank_clean;

CREATE TABLE bank_clean (
    client_id TEXT,
    first_name TEXT,
    last_name TEXT,
    gender TEXT,
    birth_date TEXT,
    phone TEXT,
    email TEXT,
    city TEXT,
    country TEXT,
    account_number TEXT,
    account_type TEXT,
    account_open_date TEXT,
    account_balance TEXT,
    currency TEXT,
    transaction_id TEXT,
    transaction_date TEXT,
    transaction_amount TEXT,
    transaction_type TEXT,
    merchant TEXT,
    loan_id TEXT,
    loan_type TEXT,
    loan_amount TEXT,
    loan_status TEXT,
    credit_score TEXT,
    card_number TEXT,
    card_type TEXT,
    card_expiry TEXT,
    card_status TEXT,
    branch_id TEXT,
    branch_city TEXT,
    employee_id TEXT,
    kyc_status TEXT,
    risk_level TEXT,
    last_login TEXT
);


-- =====================================================
-- 2) (Ixtiyoriy) bank_clean’ni darrov tiplar bilan yaratish (BU BIZDA ISHLAMADI)
-- MAQSAD:
-- Normal holatda data toza bo‘lsa, jadvalni BIGINT/DATE/NUMERIC bilan yaratib,
-- CSV ni to‘g‘ridan-to‘g‘ri shu jadvalga import qilsa bo‘ladi.
-- Lekin bizda messy data bo‘lgani uchun ba’zi ustunlarda "481.0" yoki invalid date bo‘ladi,
-- shuning uchun import paytida error chiqishi mumkin.
-- Shu sabab amalda staging (TEXT) usulini ishlatdik.
-- =====================================================
CREATE TABLE bank_clean (
  client_id BIGINT,
  first_name TEXT,
  last_name TEXT,
  gender TEXT,
  birth_date DATE,
  phone TEXT,
  email TEXT,
  city TEXT,
  country TEXT,
  account_number BIGINT,
  account_type TEXT,
  account_open_date DATE,
  account_balance NUMERIC(14,2),
  currency TEXT,
  transaction_id BIGINT,
  transaction_date DATE,
  transaction_amount NUMERIC(14,2),
  transaction_type TEXT,
  merchant TEXT,
  loan_id BIGINT,
  loan_type TEXT,
  loan_amount NUMERIC(14,2),
  loan_status TEXT,
  credit_score INT,
  card_number BIGINT,
  card_type TEXT,
  card_expiry DATE,
  card_status TEXT,
  branch_id INT,
  branch_city TEXT,
  employee_id INT,
  kyc_status TEXT,
  risk_level TEXT,
  last_login DATE
);

select count(*) from bank_clean

SELECT * FROM bank_clean LIMIT 10;

SELECT first_name, last_name, account_balance
FROM bank_clean
ORDER BY account_balance::numeric DESC
LIMIT 10;

SELECT city, COUNT(*) as total_transactions
FROM bank_clean
GROUP BY city
ORDER BY total_transactions DESC;

SELECT AVG(account_balance::numeric) as avg_balance
FROM bank_clean;


-- =====================================================
-- 3) DATA MODELING BOSHLANADI: DIM_CUSTOMERS (Mijozlar jadvali)
-- MAQSAD:
-- bank_clean ichidan mijozlarga tegishli ustunlarni ajratib, alohida jadval qilamiz.
-- Nega DIM? Bu dimension table: “mijoz kim?” degan ma’lumotlar shu yerda turadi.
--
-- Nega DISTINCT ON (client_id)?
-- Chunki bitta client_id ko‘p marta keladi (har xil transactionlar sabab).
-- Bizga esa customers jadvalida client_id 1 marta bo‘lishi kerak.
--
-- NULLIF(TRIM(...),'') nima?
-- Bo‘sh string ("") yoki faqat probel bo‘lsa, NULL ga aylantiradi.
-- Keyin ::date / ::bigint bilan convert qilish oson bo‘ladi.
-- =====================================================
DROP TABLE IF EXISTS dim_customers;

CREATE TABLE dim_customers AS
SELECT DISTINCT ON (client_id)
  NULLIF(TRIM(client_id), '')::bigint AS client_id,
  NULLIF(TRIM(first_name), '')        AS first_name,
  NULLIF(TRIM(last_name), '')         AS last_name,
  NULLIF(TRIM(gender), '')            AS gender,
  NULLIF(TRIM(birth_date), '')::date  AS birth_date,
  NULLIF(TRIM(phone), '')             AS phone,
  NULLIF(TRIM(email), '')             AS email,
  NULLIF(TRIM(city), '')              AS city,
  NULLIF(TRIM(country), '')           AS country
FROM bank_clean
WHERE NULLIF(TRIM(client_id), '') IS NOT NULL
ORDER BY client_id;

ALTER TABLE dim_customers
ADD CONSTRAINT pk_dim_customers PRIMARY KEY (client_id);



-- =====================================================
-- 4) DIM_ACCOUNTS (Hisoblar jadvali)
-- MAQSAD:
-- Har bir account (hisob raqami) bo‘yicha alohida jadval.
-- Bu yerda account_number PRIMARY KEY bo‘ladi.
--
-- FOREIGN KEY:
-- account qaysi mijozga tegishli ekanini client_id orqali bog‘laymiz.
-- Bu “relational database”ning eng muhim qismi: jadvallar bir-biriga ulanadi.
-- =====================================================

DROP TABLE IF EXISTS dim_accounts;

CREATE TABLE dim_accounts AS
SELECT DISTINCT
  NULLIF(TRIM(account_number), '')::bigint            AS account_number,
  NULLIF(TRIM(client_id), '')::bigint                 AS client_id,
  NULLIF(TRIM(account_type), '')                      AS account_type,
  NULLIF(TRIM(account_open_date), '')::date           AS account_open_date,
  NULLIF(TRIM(account_balance), '')::numeric(14,2)    AS account_balance,
  NULLIF(TRIM(currency), '')                          AS currency
FROM bank_clean
WHERE NULLIF(TRIM(account_number), '') IS NOT NULL;

ALTER TABLE dim_accounts
ADD CONSTRAINT pk_dim_accounts PRIMARY KEY (account_number);

ALTER TABLE dim_accounts
ADD CONSTRAINT fk_accounts_customer
FOREIGN KEY (client_id) REFERENCES dim_customers(client_id);



-- =====================================================
-- 4) DIM_ACCOUNTS (Hisoblar jadvali)
-- MAQSAD:
-- Har bir account (hisob raqami) bo‘yicha alohida jadval.
-- Bu yerda account_number PRIMARY KEY bo‘ladi.
--
-- FOREIGN KEY:
-- account qaysi mijozga tegishli ekanini client_id orqali bog‘laymiz.
-- Bu “relational database”ning eng muhim qismi: jadvallar bir-biriga ulanadi.
-- =====================================================

DROP TABLE IF EXISTS fact_transactions;

CREATE TABLE fact_transactions AS
SELECT
  NULLIF(TRIM(transaction_id), '')::bigint            AS transaction_id,
  NULLIF(TRIM(account_number), '')::bigint            AS account_number,
  NULLIF(TRIM(transaction_date), '')::date            AS transaction_date,
  NULLIF(TRIM(transaction_amount), '')::numeric(14,2) AS transaction_amount,
  NULLIF(TRIM(transaction_type), '')                  AS transaction_type,
  NULLIF(TRIM(merchant), '')                          AS merchant,
  NULLIF(TRIM(currency), '')                          AS currency
FROM bank_clean
WHERE NULLIF(TRIM(transaction_id), '') IS NOT NULL;

-- transaction_id duplicate bo‘lishi mumkin (dataset messy), shuning uchun PK qo‘ymaymiz hozircha.
CREATE INDEX IF NOT EXISTS idx_txn_account ON fact_transactions(account_number);
CREATE INDEX IF NOT EXISTS idx_txn_date ON fact_transactions(transaction_date);



-- =====================================================
-- 5) FACT_TRANSACTIONS (Tranzaksiyalar jadvali)
-- MAQSAD:
-- Bu “fact” jadval: asosiy harakatlar (transactionlar) shu yerda turadi.
-- Dashboard va KPI’lar ko‘pincha shu fact table’dan chiqadi.
--
-- Nega PK qo‘ymadik?
-- Dataset messy bo‘lgani uchun transaction_id takror bo‘lishi mumkin.
-- Avval analiz qilamiz, keyin kerak bo‘lsa dedup rule yozib PK qo‘yamiz.
--
-- INDEX:
-- account_number va transaction_date bo‘yicha qidirish tez bo‘lishi uchun index qo‘ydik.
-- =====================================================
DROP TABLE IF EXISTS fact_loans;

CREATE TABLE fact_loans AS
SELECT DISTINCT
  NULLIF(TRIM(loan_id), '')::bigint                    AS loan_id,
  NULLIF(TRIM(client_id), '')::bigint                  AS client_id,
  NULLIF(TRIM(loan_type), '')                          AS loan_type,
  NULLIF(TRIM(loan_status), '')                        AS loan_status,
  NULLIF(TRIM(loan_amount), '')::numeric(14,2)         AS loan_amount,

  -- FIX: "481.0" kabi qiymatlarni intga o‘tkazish
  CASE
    WHEN NULLIF(TRIM(credit_score), '') IS NULL THEN NULL
    ELSE ROUND(NULLIF(TRIM(credit_score), '')::numeric)::int
  END                                                  AS credit_score,

  NULLIF(TRIM(risk_level), '')                         AS risk_level,
  NULLIF(TRIM(kyc_status), '')                         AS kyc_status
FROM bank_clean
WHERE NULLIF(TRIM(loan_id), '') IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_loans_client ON fact_loans(client_id);


SELECT COUNT(*) FROM fact_loans;

SELECT credit_score, COUNT(*)
FROM fact_loans
GROUP BY credit_score
ORDER BY COUNT(*) DESC
LIMIT 10;



-- Qatorlar soni
SELECT
  (SELECT COUNT(*) FROM dim_customers)     AS customers,
  (SELECT COUNT(*) FROM dim_accounts)      AS accounts,
  (SELECT COUNT(*) FROM fact_transactions) AS transactions,
  (SELECT COUNT(*) FROM fact_loans)        AS loans;

-- Orphan transactions (account topilmayapti)
SELECT COUNT(*) AS orphan_transactions
FROM fact_transactions t
LEFT JOIN dim_accounts a ON a.account_number = t.account_number
WHERE a.account_number IS NULL;

-- Orphan accounts (customer topilmayapti)
SELECT COUNT(*) AS orphan_accounts
FROM dim_accounts a
LEFT JOIN dim_customers c ON c.client_id = a.client_id
WHERE c.client_id IS NULL;



SELECT c.client_id, c.first_name, c.last_name,
       SUM(t.transaction_amount) AS total_spent,
       COUNT(*) AS txn_count
FROM fact_transactions t
JOIN dim_accounts a ON a.account_number = t.account_number
JOIN dim_customers c ON c.client_id = a.client_id
GROUP BY 1,2,3
ORDER BY total_spent DESC
LIMIT 10;