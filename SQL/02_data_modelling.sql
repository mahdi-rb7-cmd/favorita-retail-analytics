USE FavoritaAnalytics;
GO


SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'stg'
ORDER BY TABLE_NAME, ORDINAL_POSITION;


SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT date) AS DistinctDates
FROM stg.holidays_events;


SELECT
    COUNT(*) AS FractionalSalesRows
FROM stg.train
WHERE sales <> FLOOR(sales);

-- Our analytical model will be a star schema with DimStore, DimProductFamily and DimDate as dimension tables 
-- and FactSales, FactTransactions and FactOils as the fact tables. 
-- Also we will have a BridgeHolidayEvent for handling events and holiday dates

-- Creating the schema if it doesn't already exist

IF SCHEMA_ID('dw') IS NULL
    EXEC('CREATE SCHEMA dw AUTHORIZATION dbo;');
GO

-- Creating dimension tables

CREATE TABLE dw.DimStore
(
    store_nbr TINYINT NOT NULL PRIMARY KEY,
    city NVARCHAR(50) NOT NULL,
    state NVARCHAR(50) NOT NULL,
    type NVARCHAR(50) NOT NULL,
    cluster TINYINT NOT NULL
);
GO

INSERT INTO dw.DimStore
    (store_nbr, city, [state], [type], cluster)
SELECT
    store_nbr, city, [state], [type], cluster
FROM stg.stores;
GO


CREATE TABLE dw.DimProductFamily
(
    family VARCHAR(100) NOT NULL PRIMARY KEY
);
GO

INSERT INTO dw.DimProductFamily (family)
SELECT DISTINCT family
FROM stg.train;
GO


CREATE TABLE dw.DimDate
(
    DateKey INT NOT NULL PRIMARY KEY,
    FullDate DATE NOT NULL UNIQUE,
    [Year] SMALLINT NOT NULL,
    [Quarter] TINYINT NOT NULL,
    [Month] TINYINT NOT NULL,
    MonthName NVARCHAR(20) NOT NULL,
    [Day] TINYINT NOT NULL,
    DayOfWeek TINYINT NOT NULL,
    DayName NVARCHAR(20) NOT NULL,
    IsWeekend BIT NOT NULL
);
GO

DECLARE @StartDate DATE;
DECLARE @EndDate DATE;

SELECT
    @StartDate = MIN(SourceDate),
    @EndDate = MAX(SourceDate)
FROM
(
    SELECT [date] AS SourceDate FROM stg.train
    UNION ALL
    SELECT [date] FROM stg.test
    UNION ALL
    SELECT [date] FROM stg.transactions
    UNION ALL
    SELECT [date] FROM stg.oil
    UNION ALL
    SELECT [date] FROM stg.holidays_events
) AS AllDates;

;WITH Calendar AS
(
    SELECT @StartDate AS CalendarDate

    UNION ALL

    SELECT DATEADD(DAY, 1, CalendarDate)
    FROM Calendar
    WHERE CalendarDate < @EndDate
)
INSERT INTO dw.DimDate
(
    DateKey, FullDate, [Year], [Quarter], [Month],
    MonthName, [Day], DayOfWeek, DayName, IsWeekend
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), CalendarDate, 112)),
    CalendarDate,
    YEAR(CalendarDate),
    DATEPART(QUARTER, CalendarDate),
    MONTH(CalendarDate),
    DATENAME(MONTH, CalendarDate),
    DAY(CalendarDate),
    ((DATEDIFF(DAY, '19000101', CalendarDate) % 7) + 1),
    DATENAME(WEEKDAY, CalendarDate),
    CASE
        WHEN ((DATEDIFF(DAY, '19000101', CalendarDate) % 7) + 1)
             IN (6, 7)
        THEN 1 ELSE 0
    END
FROM Calendar
OPTION (MAXRECURSION 0);


SELECT
    COUNT(*) AS CalendarDays,
    MIN(FullDate) AS FirstDate,
    MAX(FullDate) AS LastDate
FROM dw.DimDate;


-- Creating Fact tables

CREATE TABLE dw.FactSales
(
    DateKey INT NOT NULL,
    store_nbr TINYINT NOT NULL,
    family VARCHAR(100) NOT NULL,
    sales DECIMAL(18,4) NOT NULL,
    onpromotion INT NOT NULL,

    CONSTRAINT PK_FactSales
        PRIMARY KEY (DateKey, store_nbr, family),

    CONSTRAINT FK_FactSales_Date
        FOREIGN KEY (DateKey)
        REFERENCES dw.DimDate(DateKey),

    CONSTRAINT FK_FactSales_Store
        FOREIGN KEY (store_nbr)
        REFERENCES dw.DimStore(store_nbr),

    CONSTRAINT FK_FactSales_Family
        FOREIGN KEY (family)
        REFERENCES dw.DimProductFamily(family)
);

INSERT INTO dw.FactSales
(
    DateKey, store_nbr, family, sales, onpromotion
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), t.[date], 112)),
    CONVERT(TINYINT, t.store_nbr),
    t.family,
    CONVERT(DECIMAL(18,4), t.sales),
    t.onpromotion
FROM stg.train AS t;


CREATE TABLE dw.FactTransactions
(
    DateKey INT NOT NULL,
    store_nbr TINYINT NOT NULL,
    transactions INT NOT NULL,

    CONSTRAINT PK_FactTransactions
        PRIMARY KEY (DateKey, store_nbr),

    CONSTRAINT FK_FactTransactions_Date
        FOREIGN KEY (DateKey)
        REFERENCES dw.DimDate(DateKey),

    CONSTRAINT FK_FactTransactions_Store
        FOREIGN KEY (store_nbr)
        REFERENCES dw.DimStore(store_nbr)
);

INSERT INTO dw.FactTransactions
(
    DateKey, store_nbr, transactions
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), [date], 112)),
    store_nbr,
    CONVERT(INT, transactions)
FROM stg.transactions;


CREATE TABLE dw.FactOil
(
    DateKey INT NOT NULL PRIMARY KEY,
    dcoilwtico DECIMAL(10,4) NULL,

    CONSTRAINT FK_FactOil_Date
        FOREIGN KEY (DateKey)
        REFERENCES dw.DimDate(DateKey)
);

INSERT INTO dw.FactOil
(
    DateKey, dcoilwtico
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), [date], 112)),
    CONVERT(DECIMAL(10,4), dcoilwtico)
FROM stg.oil;

-- Creating the BridgeHolidayEvent table

CREATE TABLE dw.BridgeHolidayEvent
(
    HolidayEventKey INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    DateKey INT NOT NULL,
    [type] NVARCHAR(50) NOT NULL,
    locale NVARCHAR(50) NOT NULL,
    locale_name NVARCHAR(50) NOT NULL,
    [description] NVARCHAR(100) NOT NULL,
    transferred BIT NOT NULL,

    CONSTRAINT FK_BridgeHolidayEvent_Date
        FOREIGN KEY (DateKey)
        REFERENCES dw.DimDate(DateKey)
);

INSERT INTO dw.BridgeHolidayEvent
(
    DateKey, [type], locale, locale_name,
    [description], transferred
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), [date], 112)),
    [type],
    locale,
    locale_name,
    [description],
    transferred
FROM stg.holidays_events;


SELECT 'DimDate' AS TableName, COUNT(*) AS Rows FROM dw.DimDate
UNION ALL
SELECT 'DimStore', COUNT(*) FROM dw.DimStore
UNION ALL
SELECT 'DimProductFamily', COUNT(*) FROM dw.DimProductFamily
UNION ALL
SELECT 'FactSales', COUNT(*) FROM dw.FactSales
UNION ALL
SELECT 'FactTransactions', COUNT(*) FROM dw.FactTransactions
UNION ALL
SELECT 'FactOil', COUNT(*) FROM dw.FactOil
UNION ALL
SELECT 'BridgeHolidayEvent', COUNT(*) FROM dw.BridgeHolidayEvent;


-- Verifying Fact table grains

-- FactSales: one row per date, store, family
SELECT DateKey, store_nbr, family, COUNT(*) AS RowsCount
FROM dw.FactSales
GROUP BY DateKey, store_nbr, family
HAVING COUNT(*) > 1;

-- FactTransactions: one row per date, store
SELECT DateKey, store_nbr, COUNT(*) AS RowsCount
FROM dw.FactTransactions
GROUP BY DateKey, store_nbr
HAVING COUNT(*) > 1;

-- FactOil: one row per date
SELECT DateKey, COUNT(*) AS RowsCount
FROM dw.FactOil
GROUP BY DateKey
HAVING COUNT(*) > 1;


-- Verifying foreign-key coverage

-- FactSales -> dimensions
SELECT COUNT(*) AS OrphanSalesDates
FROM dw.FactSales f
LEFT JOIN dw.DimDate d ON f.DateKey = d.DateKey
WHERE d.DateKey IS NULL;

SELECT COUNT(*) AS OrphanSalesStores
FROM dw.FactSales f
LEFT JOIN dw.DimStore s ON f.store_nbr = s.store_nbr
WHERE s.store_nbr IS NULL;

SELECT COUNT(*) AS OrphanSalesFamilies
FROM dw.FactSales f
LEFT JOIN dw.DimProductFamily p ON f.family = p.family
WHERE p.family IS NULL;

-- FactTransactions -> dimensions
SELECT COUNT(*) AS OrphanTransactionDates
FROM dw.FactTransactions f
LEFT JOIN dw.DimDate d ON f.DateKey = d.DateKey
WHERE d.DateKey IS NULL;

SELECT COUNT(*) AS OrphanTransactionStores
FROM dw.FactTransactions f
LEFT JOIN dw.DimStore s ON f.store_nbr = s.store_nbr
WHERE s.store_nbr IS NULL;

-- FactOil -> date
SELECT COUNT(*) AS OrphanOilDates
FROM dw.FactOil f
LEFT JOIN dw.DimDate d ON f.DateKey = d.DateKey
WHERE d.DateKey IS NULL;

-- BridgeHolidayEvent -> date
SELECT COUNT(*) AS OrphanHolidayDates
FROM dw.BridgeHolidayEvent h
LEFT JOIN dw.DimDate d ON h.DateKey = d.DateKey
WHERE d.DateKey IS NULL;

