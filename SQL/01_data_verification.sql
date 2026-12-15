
CREATE DATABASE FavoritaAnalytics;
GO
 
USE FavoritaAnalytics;
GO

SELECT DB_NAME() AS CurrentDatabase;

CREATE SCHEMA stg;
GO

CREATE TABLE stg.train
(
    id          BIGINT,
    date        DATE,
    store_nbr   INT,
    family      VARCHAR(100),
    sales       FLOAT,
    onpromotion INT
);


BULK INSERT stg.train
FROM 'C:\Users\lenovo\Desktop\Second Portfolio Project\Data\Raw\train.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    ROWTERMINATOR = '0x0a',
    TABLOCK,
    BATCHSIZE = 100000,
    MAXERRORS = 100
);

SELECT
    MIN(date) AS FirstDate,
    MAX(date) AS LastDate,
    COUNT(DISTINCT store_nbr) AS Stores,
    COUNT(DISTINCT family) AS Families,
    COUNT(DISTINCT date) AS Days
FROM stg.train;


SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT CONCAT(
        CONVERT(varchar(10), date, 120), '|',
        store_nbr, '|',
        family
    )) AS DistinctGrain,
    COUNT(*) - COUNT(DISTINCT CONCAT(
        CONVERT(varchar(10), date, 120), '|',
        store_nbr, '|',
        family
    )) AS DuplicateRows
FROM stg.train;

-- No Duplicates

SELECT
    SUM(CASE WHEN date IS NULL THEN 1 ELSE 0 END) AS NullDates,
    SUM(CASE WHEN store_nbr IS NULL THEN 1 ELSE 0 END) AS NullStores,
    SUM(CASE WHEN family IS NULL THEN 1 ELSE 0 END) AS NullFamilies,
    SUM(CASE WHEN sales IS NULL THEN 1 ELSE 0 END) AS NullSales,
    SUM(CASE WHEN onpromotion IS NULL THEN 1 ELSE 0 END) AS NullPromotions
FROM stg.train;

SELECT
    MIN(sales) AS MinSales,
    MAX(sales) AS MaxSales,
    AVG(sales) AS AvgSales,
    MIN(onpromotion) AS MinPromotion,
    MAX(onpromotion) AS MaxPromotion
FROM stg.train;


SELECT
    SUM(CASE WHEN sales < 0 THEN 1 ELSE 0 END) AS NegativeSales,
    SUM(CASE WHEN sales = 0 THEN 1 ELSE 0 END) AS ZeroSales,
    SUM(CASE WHEN onpromotion < 0 THEN 1 ELSE 0 END) AS NegativePromotions
FROM stg.train;


SELECT COUNT(*) AS StoreRows,
       COUNT(DISTINCT store_nbr) AS UniqueStores
FROM stg.stores;


SELECT DISTINCT t.store_nbr
FROM stg.train t
LEFT JOIN stg.stores s
    ON t.store_nbr = s.store_nbr
WHERE s.store_nbr IS NULL;


SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, TABLE_NAME;


/*
DATA VERIFICATION — FINDINGS

1. The imported training dataset contains 3,000,888 records covering
   2013-01-01 through 2017-08-15, spanning 1,684 distinct dates.

2. The dataset includes 54 stores and 33 product families.

3. No duplicate records were found at the date-store-family grain.
   Each imported record represents a unique combination.

4. No NULL values were found in the checked training columns.
   However, the imported SQL metadata marks these columns as nullable,
   so this should be addressed when designing curated tables.

5. Sales values contain no negatives. Approximately 31.3% of observations
   have zero sales, which are valid observations and should be retained.

6. Sales represent units sold, not monetary revenue. The sales distribution
   may be highly skewed, so averages should be interpreted cautiously.

7. Promotion values are nonnegative counts, not binary indicators.
   The maximum observed value is 741.

8. The stores table contains 54 unique store identifiers, and every store
   referenced in the training data has a matching store record.

9. The cluster column represents store groupings, but its precise meaning
   and assignment methodology are not sufficiently documented. It will be
   treated as a categorical attribute rather than a quantitative measure.

10. The imported dataset is substantially smaller than the original
    competition dataset. Its current coverage is sufficient for analysis,
    but conclusions will be limited to the available subset.

11. Source tables have inconsistent data types for corresponding fields.
    For example, store_nbr is INT in train but TINYINT in other tables;
    onpromotion is INT in train but SMALLINT in test.
    These inconsistencies should be standardized in the curated model.

12. The oil price column permits NULL values, which may reflect missing
    observations in the source and should not be automatically discarded.

13. The holidays_events table may contain multiple events on the same date.
    Its grain must be examined before joining it to daily sales data.

14. The sample_submission table is a competition prediction template and
    is not required for the analytical project.
*/

