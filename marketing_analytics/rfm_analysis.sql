/* 
   Online Retail II – Data Cleaning + RFM Segmentation (SQLite)
   James Pan
   10-5-26
 */
 ---Sanity check
SELECT count(*) FROM online_retail_II2009_2010;
SELECT count(*) FROM online_retail_II2010_2011;

--Checking table overlap
SELECT COUNT(*) AS overlapping_rows
FROM online_retail_II2010_2011
WHERE Invoice IN (SELECT Invoice FROM online_retail_II2009_2010);


 --Step 1: Combine raw tables
 DROP TABLE IF EXISTS retail_raw;
 
CREATE TABLE retail_raw AS
SELECT * FROM online_retail_II2009_2010
UNION ALL
SELECT * FROM online_retail_II2010_2011
WHERE Invoice NOT IN (SELECT Invoice FROM online_retail_II2009_2010);

--Column Check
SELECT * FROM retail_raw LIMIT 5;
--Rename Customer ID 
ALTER TABLE retail_raw
RENAME COLUMN "Customer ID" to "Customer_ID";

--Total Rows
SELECT COUNT(*) AS total_rows FROM retail_raw;

--Check "Customer ID" renamed to "Customer_ID"
SELECT * FROM retail_raw LIMIT 5;
--Unique Customers
SELECT COUNT(DISTINCT Customer_ID) AS unique_customers FROM retail_raw;
--Unique Invoices
SELECT COUNT(DISTINCT Invoice) AS unique_invoices FROM retail_raw;

--Cancelled Orders
SELECT COUNT(*) AS cancelled_orders 
FROM retail_raw 
WHERE Invoice LIKE 'C%';
--19494 Cancelled Orders
--Null 
SELECT COUNT(*) AS null_customers
FROM retail_raw
WHERE Customer_ID IS NULL;
--243007 Null Customers 

-- Bad quantities
SELECT COUNT(*) AS bad_quantity
FROM retail_raw
WHERE Quantity <= 0;
--22950 bad quantities

-- Bad prices
SELECT COUNT(*) AS bad_price
FROM retail_raw
WHERE Price <= 0;
--6207 bad prices

 DROP TABLE IF EXISTS retail_clean;
 
CREATE TABLE retail_clean AS
SELECT
    Invoice,
    StockCode,
    Description,
    Quantity,
    InvoiceDate,
    Price,
    Customer_ID,
    Country,
    ROUND(Quantity * Price, 2) AS LineTotal
FROM retail_raw
WHERE
    Customer_ID IS NOT NULL        -- remove guest checkouts
    AND Invoice NOT LIKE 'C%'      -- remove cancellations
    AND Quantity > 0               -- remove bad quantities
    AND Price > 0;
	
	SELECT * FROM retail_clean LIMIT 5;
	
--Checking row count after removing guest checkouts, removing cancellations, and removing bad quantities
SELECT count(*) FROM retail_clean AS total_rows;

--Checking percentage we kept
SELECT 
    CONCAT(ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM retail_raw), 1) , "%")AS pct_kept
FROM retail_clean;
--75.5 percent of the data was kept after 

-- Date range of clean data
SELECT 
    MIN(InvoiceDate) AS earliest,
    MAX(InvoiceDate) AS latest
FROM retail_clean;
--Ranges from Jan 10 2010 to September 9th 2011, about 20 months of data 

--How many unique customers were there? 
SELECT COUNT(DISTINCT Customer_ID) AS clean_customers
FROM retail_clean;
--5878 unique customers 

--Of those customers, who spent the most?
SELECT Customer_ID, sum(LineTotal) AS total_spent
FROM retail_clean
GROUP BY Customer_ID
ORDER BY total_spent DESC
LIMIT 10;


SELECT MAX(InvoiceDate),MIN(InvoiceDate)
FROM retail_clean;


ALTER TABLE retail_clean
ADD Invoice_Date_Clean datetime;


--Getting the month value to clean the date
SELECT substr(InvoiceDate,1, instr(InvoiceDate, '/') - 1)
FROM retail_clean;


--Getting the day value to clean the date
SELECT (substr(InvoiceDate, instr(InvoiceDate, '/') + 1, instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/') -1))
FROM retail_clean;

-- Getting the year value to clean the date
SELECT '20' || substr(InvoiceDate,
    instr(InvoiceDate, '/') + 1 + instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/'),
    2)
FROM retail_clean
LIMIT 5;

--Assembling Date Query 
SELECT julianday(
    '20' || substr(InvoiceDate, instr(InvoiceDate, '/') + 1 + instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/'), 2)
    || '-' ||
    printf('%02d', substr(InvoiceDate, 1, instr(InvoiceDate, '/') - 1))
    || '-' ||
    printf('%02d', substr(InvoiceDate, instr(InvoiceDate, '/') + 1, instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/') - 1))
)
FROM retail_clean
LIMIT 5;

SELECT 
    InvoiceDate,
    '20' || substr(InvoiceDate, instr(InvoiceDate, '/') + 1 + instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/'), 2)
    || '-' ||
    printf('%02d', substr(InvoiceDate, 1, instr(InvoiceDate, '/') - 1))
    || '-' ||
    printf('%02d', substr(InvoiceDate, instr(InvoiceDate, '/') + 1, instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/') - 1)) AS Invoice_Date_Clean
FROM retail_clean
LIMIT 10;


UPDATE retail_clean 
SET Invoice_Date_Clean = 
    '20' || substr(InvoiceDate, instr(InvoiceDate, '/') + 1 + instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/'), 2)
    || '-' ||
    printf('%02d', substr(InvoiceDate, 1, instr(InvoiceDate, '/') - 1))
    || '-' ||
    printf('%02d', substr(InvoiceDate, instr(InvoiceDate, '/') + 1, instr(substr(InvoiceDate, instr(InvoiceDate, '/') + 1), '/') - 1));

	SELECT * FROM 
	retail_clean 
	LIMIT 5;
	
SELECT Customer_ID, Country,(julianday('2011-09-09 09:52:00') - julianday(MAX(Invoice_Date_Clean))) AS days_since_purchase
FROM retail_clean
GROUP BY Customer_ID,Country;
	
DROP TABLE IF EXISTS rfm_raw;
CREATE TABLE rfm_raw AS
WITH latest_country AS (
    SELECT
        Customer_ID,
        Country,
        ROW_NUMBER() OVER (
            PARTITION BY Customer_ID
            ORDER BY Invoice_Date_Clean DESC, Invoice DESC
        ) AS rn
    FROM retail_clean
)
SELECT
    c.Customer_ID,
    lc.Country,
    julianday('2011-12-09') - julianday(MAX(c.Invoice_Date_Clean)) AS Recency,
    COUNT(DISTINCT c.Invoice) AS Frequency,
    ROUND(SUM(c.LineTotal), 2) AS Revenue
FROM retail_clean c
JOIN latest_country lc
    ON lc.Customer_ID = c.Customer_ID AND lc.rn = 1
GROUP BY c.Customer_ID, lc.Country;

-- Should return exactly 5878
SELECT COUNT(DISTINCT(Customer_ID)) FROM rfm_raw;

-- Look at the spread of each metric
SELECT
    ROUND(MIN(Recency))  AS min_recency,
    ROUND(AVG(Recency))  AS avg_recency,
    ROUND(MAX(Recency))  AS max_recency,

    MIN(Frequency)       AS min_freq,
    ROUND(AVG(Frequency)) AS avg_freq,
    MAX(Frequency)       AS max_freq,

    ROUND(MIN(Revenue))  AS min_spend,
    ROUND(AVG(Revenue))  AS avg_spend,
    ROUND(MAX(Revenue))  AS max_spend
FROM rfm_raw;

-- Minimum rececny is -91, will look into the negative numbers, actual max date is 12/9/11 at 10:10
SELECT *
FROM retail_clean
GROUP BY Customer_ID
HAVING (julianday('2011-09-09 09:52:00') - julianday(MAX(Invoice_Date_Clean))) < 0
ORDER BY Invoice_Date_Clean DESC;

/*SELECT * 
FROM retail_clean
WHERE Customer_ID = 17056
ORDER BY Invoice_Date_Clean ASC*/; 
-- Looks like recency is flipped, will look into it more

SELECT DISTINCT(Description)
FROM retail_clean;

SELECT Invoice_Date_Clean, InvoiceDate, Customer_ID
FROM retail_clean
GROUP BY Customer_ID, Invoice_Date_Clean, InvoiceDate
ORDER BY Invoice_Date_Clean DESC
LIMIT 5;

DROP TABLE IF EXISTS rfm_scored;
CREATE TABLE rfm_scored AS
WITH ntile_scores AS (
    SELECT
        Customer_ID ,
        Country ,
        Recency ,
        Frequency ,
        Revenue ,
        -- Recency: lower days = better, so we reverse the scoring
        6 - NTILE(5) OVER (ORDER BY Recency ASC, Customer_ID) AS R_Score,
        -- Frequency: fixed cutoffs so customers with equal order counts always get equal scores
        CASE
            WHEN Frequency = 1 THEN 1
            WHEN Frequency = 2 THEN 2
            WHEN Frequency <= 4 THEN 3
            WHEN Frequency <= 8 THEN 4
            ELSE 5
        END AS F_Score ,
        NTILE(5) OVER (ORDER BY Revenue ASC, Customer_ID) AS M_Score 
    FROM rfm_raw
)
SELECT
    Customer_ID,
    Country,
    Recency,
    Frequency,
    Revenue,
    R_Score,
    F_Score,
    M_Score,
    R_Score + F_Score + M_Score AS RFM_Total ,
    CASE
        WHEN R_Score >= 4 AND F_Score >= 4 AND M_Score >= 4 THEN 'Champion'
        WHEN R_Score >= 3 AND F_Score >= 3 THEN 'Loyal Customer'
        WHEN R_Score >= 4 AND F_Score <= 2 THEN 'New Customer'
        WHEN R_Score <= 2 AND F_Score >= 3 THEN 'At Risk'
        WHEN R_Score <= 2 AND F_Score <= 2 THEN 'Lost'
        ELSE 'Potential Loyalist'
    END AS Segment 
FROM ntile_scores;

SELECT *
 FROM rfm_scored
 LIMIT 10;
 
 SELECT
    Segment,
    COUNT(*) AS customer_count,
    ROUND(AVG(Recency)) AS avg_recency_days,
    ROUND(AVG(Frequency)) AS avg_orders,
    ROUND(AVG(Revenue)) AS avg_spend,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM rfm_scored), 1) AS pct_of_customers
FROM rfm_scored
GROUP BY Segment
ORDER BY avg_spend DESC;

SELECT * FROM 
rfm_scored;

SELECT * 
FROM retail_clean;



/*SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT Customer_ID) AS distinct_customers,
    COUNT(*) - COUNT(DISTINCT Customer_ID) AS duplicate_rows
FROM rfm_raw;


--Checking number of actual customers
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT Customer_ID) AS distinct_customers,
    COUNT(*) - COUNT(DISTINCT Customer_ID) AS duplicate_rows
FROM rfm_raw;
--5878 Customers 13 duplicate rows 

SELECT Customer_ID, COUNT(*) AS row_count
FROM rfm_raw
GROUP BY Customer_ID
HAVING COUNT(*) > 1
ORDER BY row_count DESC;*/



