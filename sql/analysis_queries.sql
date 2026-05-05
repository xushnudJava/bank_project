-- =====================================================
-- ANALYSIS QUERIES: BANK DATA ANALYSIS PROJECT
-- MAQSAD:
-- Bu fayl bank ma’lumotlari asosida KPI va biznes insightlarni chiqarish uchun yozilgan.
-- Har bir query dashboard va biznes qaror qabul qilish uchun ishlatiladi.
-- =====================================================


-- =====================================================
-- 1. TOTAL CUSTOMERS COUNT
-- MAQSAD: Bankda nechta unique mijoz borligini aniqlash
-- =====================================================
SELECT COUNT(*) AS total_customers
FROM dim_customers;



-- =====================================================
-- 2. TOTAL ACCOUNTS COUNT
-- MAQSAD: Bankda nechta hisob (account) mavjudligini aniqlash
-- =====================================================
SELECT COUNT(*) AS total_accounts
FROM dim_accounts;



-- =====================================================
-- 3. TOTAL TRANSACTION VOLUME
-- MAQSAD: Bank orqali qancha umumiy pul aylanayotganini aniqlash
-- =====================================================
SELECT 
    COUNT(*) AS total_transactions,
    SUM(transaction_amount) AS total_transaction_amount
FROM fact_transactions;



-- =====================================================
-- 4. MONTHLY TRANSACTION TREND
-- MAQSAD: Oylar bo‘yicha transaction trendini aniqlash (dashboard uchun)
-- =====================================================
SELECT 
    DATE_TRUNC('month', transaction_date) AS month,
    COUNT(*) AS transaction_count,
    SUM(transaction_amount) AS total_amount
FROM fact_transactions
GROUP BY month
ORDER BY month;



-- =====================================================
-- 5. TOP 10 MOST VALUABLE CUSTOMERS
-- MAQSAD: Eng ko‘p pul aylantirgan mijozlarni aniqlash
-- =====================================================
SELECT 
    c.client_id,
    c.first_name,
    c.last_name,
    SUM(t.transaction_amount) AS total_spent
FROM fact_transactions t
JOIN dim_accounts a ON t.account_number = a.account_number
JOIN dim_customers c ON a.client_id = c.client_id
GROUP BY c.client_id, c.first_name, c.last_name
ORDER BY total_spent DESC
LIMIT 10;



-- =====================================================
-- 6. AVERAGE ACCOUNT BALANCE
-- MAQSAD: Bankdagi o‘rtacha hisob balansini aniqlash
-- =====================================================
SELECT 
    AVG(account_balance) AS avg_balance,
    MIN(account_balance) AS min_balance,
    MAX(account_balance) AS max_balance
FROM dim_accounts;



-- =====================================================
-- 7. CUSTOMER DISTRIBUTION BY CITY
-- MAQSAD: Qaysi shaharda mijozlar ko‘pligini aniqlash
-- =====================================================
SELECT 
    city,
    COUNT(*) AS total_customers
FROM dim_customers
GROUP BY city
ORDER BY total_customers DESC;



-- =====================================================
-- 8. TRANSACTION DISTRIBUTION BY ACCOUNT TYPE
-- MAQSAD: Qaysi account type eng aktiv ekanini aniqlash
-- =====================================================
SELECT 
    a.account_type,
    COUNT(t.transaction_id) AS total_transactions,
    SUM(t.transaction_amount) AS total_amount
FROM fact_transactions t
JOIN dim_accounts a ON t.account_number = a.account_number
GROUP BY a.account_type
ORDER BY total_amount DESC;



-- =====================================================
-- 9. LOAN APPROVAL RATE
-- MAQSAD: Loan approval va rejection statistikasi
-- =====================================================
SELECT 
    loan_status,
    COUNT(*) AS total_loans,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM fact_loans
GROUP BY loan_status;



-- =====================================================
-- 10. LOAN RISK ANALYSIS
-- MAQSAD: Risk level bo‘yicha loan summasini aniqlash
-- =====================================================
SELECT 
    risk_level,
    COUNT(*) AS total_loans,
    SUM(loan_amount) AS total_amount
FROM fact_loans
GROUP BY risk_level
ORDER BY total_amount DESC;



-- =====================================================
-- 11. CREDIT SCORE DISTRIBUTION
-- MAQSAD: Credit score segmentatsiyasi
-- =====================================================
SELECT 
    CASE 
        WHEN credit_score < 500 THEN 'Very Low'
        WHEN credit_score < 600 THEN 'Low'
        WHEN credit_score < 700 THEN 'Medium'
        WHEN credit_score < 800 THEN 'Good'
        ELSE 'Excellent'
    END AS credit_category,
    COUNT(*) AS total_clients
FROM fact_loans
GROUP BY credit_category
ORDER BY total_clients DESC;



-- =====================================================
-- 12. DAILY TRANSACTION ACTIVITY
-- MAQSAD: Kunlik transaction aktivligini aniqlash
-- =====================================================
SELECT 
    transaction_date,
    COUNT(*) AS total_transactions,
    SUM(transaction_amount) AS total_amount
FROM fact_transactions
GROUP BY transaction_date
ORDER BY transaction_date;



-- =====================================================
-- 13. TOP MERCHANTS BY TRANSACTION VOLUME
-- MAQSAD: Eng ko‘p ishlatiladigan merchantlarni aniqlash
-- =====================================================
SELECT 
    merchant,
    COUNT(*) AS total_transactions,
    SUM(transaction_amount) AS total_amount
FROM fact_transactions
GROUP BY merchant
ORDER BY total_amount DESC
LIMIT 10;



-- =====================================================
-- 14. ACCOUNT BALANCE DISTRIBUTION BY CURRENCY
-- MAQSAD: Valyuta bo‘yicha balans statistikasi
-- =====================================================
SELECT 
    currency,
    COUNT(*) AS total_accounts,
    SUM(account_balance) AS total_balance
FROM dim_accounts
GROUP BY currency
ORDER BY total_balance DESC;



-- =====================================================
-- 15. HIGH VALUE TRANSACTIONS (Fraud Detection Candidate)
-- MAQSAD: Juda katta transactionlarni aniqlash
-- =====================================================
SELECT *
FROM fact_transactions
WHERE transaction_amount > (
    SELECT AVG(transaction_amount) * 5
    FROM fact_transactions
)
ORDER BY transaction_amount DESC;