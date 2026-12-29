# Corporación Favorita — Retail Time-Series Analytics & Business Intelligence

## 1. Project Overview

This project analyzes retail sales and related operational data from the Corporación Favorita dataset to identify sales trends, store and product-family performance, and potential relationships between sales and business drivers.

The project follows an end-to-end Data Analyst workflow using **SQL Server, Python, and Power BI**.

The analysis focuses on descriptive and exploratory business intelligence. It does not attempt to build a sales forecasting or machine-learning model.

## 2. Business Objectives

The project addresses four main objectives:

- Understand sales behavior and temporal patterns.
- Identify differences in performance across stores and product families.
- Examine associations between sales, promotions, transaction volume, oil prices, and holidays.
- Build an interactive Power BI report to communicate findings.

## 3. Tools and Technologies

| Tool | Purpose |
|---|---|
| SQL Server | Data staging, transformation, warehouse design, and validation |
| Python | Exploratory data analysis and statistical analysis |
| Pandas | Data manipulation and analysis |
| Matplotlib / Seaborn | Exploratory visualizations |
| Power BI | Data modeling, DAX measures, and interactive reporting |
| Git / GitHub | Version control and project documentation |

## 4. Dataset

The project uses the Corporación Favorita retail dataset, originally published for a Kaggle forecasting competition.

Link of the dataset on Kaggle: 
https://www.kaggle.com/competitions/store-sales-time-series-forecasting?utm_source=chatgpt.com

Source tables used:

- `train.csv` — historical sales observations.
- `test.csv` — competition test data.
- `stores.csv` — store attributes.
- `transactions.csv` — daily store transaction counts.
- `oil.csv` — daily oil prices.
- `holidays_events.csv` — holidays and other events.

`sample_submission.csv` was not needed for the business analysis.

### Dataset limitations

The project uses a reduced `train.csv` subset rather than the competition's full original training file.

- Training observations: **3,000,888**
- Date range: **2013-01-01 to 2017-08-15**
- Stores: **54**
- Product families: **33**

The subset's selection method is not documented here. Findings should therefore not be assumed to represent the complete original competition dataset.

Additional considerations:

- The `sales` field represents units sold, not monetary revenue or profit.
- Fractional sales values are possible because some products are sold by weight.
- Zero-sales observations are retained and do not necessarily indicate store closures.
- `onpromotion` represents a count/quantity of promoted items, not a binary campaign indicator or discount percentage.
- The holiday/event source can contain multiple event records for the same date.
- Observational relationships do not establish causation.

## 5. SQL Server Data Warehouse

The project uses a multi-fact star schema (fact constellation) with shared dimensions.

### Dimensions

| Table | Description |
|---|---|
| `dw.DimDate` | Calendar attributes and date keys |
| `dw.DimStore` | Store attributes, including city, state, type, and cluster |
| `dw.DimProductFamily` | Product-family descriptions |

### Fact and event tables

| Table | Grain |
|---|---|
| `dw.FactSales` | Date × Store × Product Family |
| `dw.FactTransactions` | Date × Store |
| `dw.FactOil` | One record per date |
| `dw.BridgeHolidayEvent` | One source holiday/event record |

The holiday/event table retains individual event records because multiple events can occur on the same date.

### Data warehouse validation

The following checks were performed:

- Staging and warehouse row counts match for sales, transactions, oil, and holiday/event data.
- Duplicate-grain checks returned no records for the tested fact tables.
- Foreign-key checks returned no orphan records for the tested relationships.
- Store and product-family references were validated against their dimensions.

These checks establish consistency for the tested conditions; they do not prove that every business rule or transformation is correct.

## 6. Exploratory Data Analysis

Python was used to investigate 16 analytical questions across three areas.

### 01. Sales Distribution and Data Behavior

1. How are sales generally distributed?
2. How frequent are zero-sales observations? And are they in correlation with anything?
3. Are there unusual or potentially anomalous sales observations?

### 02. Temporal Analysis

4. How do daily and monthly sales evolve over time?
5. Is there a weekly sales pattern?
6. Is there a monthly or seasonal sales pattern?
7. How do sales differ across years?
8. How is year-over-year growth?
9. How do sales behave around major year-end holidays, including New Year and Christmas?
10. Are sales associated with holidays and transferred holidays?

### 03. Sales Segmentation and Potential Drivers

11. Which stores generate the most sales?
12. Which product families generate the most sales?
13. How do sales trends differ across stores and product families?
14. Are sales associated with promotion activity?
15. Are sales associated with transaction counts?
16. Are sales associated with oil prices?

## 7. Key Findings

### Sales distribution and zero sales

- Sales are strongly right-skewed, with a substantial difference between the mean and median.
- Approximately **31.3%** of observations have zero sales.
- Zero-sales frequency varies substantially across product families and stores.
- Several extreme observations were flagged for further investigation; none were automatically classified as errors or removed.

### Temporal patterns

- Total annual sales increased from 2013 through 2016.
- Saturday and Sunday had the highest average daily sales; Thursday had the lowest.
- December had the highest pooled monthly average, although annual growth affects pooled comparisons.
- December 25 had no recorded sales observations in the analyzed years.
- 2017 is a partial year and is not directly comparable with complete years.

### Store and product-family performance

- Store 44 generated the highest total sales.
- Quito accounted for eight of the ten highest-selling stores.
- GROCERY I was the largest product family, representing approximately **32%** of total unit sales.
- The five largest product families accounted for approximately **78.7%** of total unit sales.
- Store and product-family growth patterns varied considerably.

### Promotions

- Promoted observations had substantially higher average sales than non-promoted observations.
- Average sales increased across the analyzed promotion-count groups.
- These are descriptive associations, not evidence that promotions caused the higher sales.

### Transactions

- Daily sales and transaction volume showed a strong positive correlation.
- The relationship varied across individual stores.

### Oil prices

- Daily sales levels and oil prices showed a strong negative raw correlation.
- However, daily percentage changes in sales and oil prices had virtually no linear correlation.
- The raw correlation is likely influenced by opposing long-term trends and should not be interpreted as a direct business relationship.

### Holidays

- Regular and transferred holiday dates were analyzed only where sales observations were available.
- The analysis identified **146 regular holiday dates** and **9 transferred holiday dates** in the sales observation period.
- Regular holidays had average daily sales close to non-holiday days.
- Transferred holidays showed lower average daily sales, but the number of observations was small.

## 8. Power BI Report

The Power BI report contains seven analytical pages and one separate technical validation page.

### Analytical pages

1. **Sales Trends — Overview**
2. **Sales Trends — Seasonality**
3. **Store Performance**
4. **Product Family Performance**
5. **Promotion Analysis**
6. **Transaction Analysis**
7. **Holiday Analysis**

## Power BI Dashboard

### Sales Trends — Overview
![Sales Trends — Overview](Screenshots/Page01.png)

### Sales Trends — Seasonality
![Sales Trends — Seasonality](Screenshots/Page02.png)

### Store Performance
![Store Performance](Screenshots/Page03.png)

### Product Family Performance
![Product Family Performance](Screenshots/Page04.png)

### Promotion Analysis
![Promotion Analysis](Screenshots/Page05.png)

### Transaction Analysis
![Transaction Analysis](Screenshots/Page06.png)

### Holiday Analysis
![Holiday Analysis](Screenshots/Page07.png)

### Technical validation

A separate **Measure Validations** page was retained in the Power BI file for checking DAX calculations. It is hidden from normal report navigation.

The report uses a shared date dimension, relationships between dimensions and facts, DAX measures, and interactive slicers and visual interactions.

## 9. Limitations and Interpretation

- The reduced training dataset limits generalizability to the full competition dataset.
- Sales represent units, not revenue, margin, or profitability.
- The available promotion field does not provide discount depth, campaign cost, or full campaign details.
- Store type and cluster labels are not interpreted as having specific business meanings without supporting documentation.
- Some geographic comparisons are descriptive and do not establish why performance differs.
- Correlations and group comparisons do not establish causation.
- The dataset does not provide enough information to determine the exact reason for every zero-sales or anomalous observation.

## 10. Project Workflow

1. Data audit and understanding.
2. SQL Server database design and data preparation.
3. Exploratory time-series analysis in Python.
4. Advanced statistical and business analysis.
5. Power BI dashboard development.
6. Dashboard refinement and validation.
7. Project documentation and presentation.

## 11. Conclusion

This project demonstrates an end-to-end retail analytics workflow, from raw data inspection and SQL Server warehouse design to Python-based exploratory analysis and interactive Power BI reporting.

The main outcome is a documented analytical dataset and business intelligence report that communicate sales behavior, performance differences, temporal patterns, and potential business drivers while explicitly recognizing the limitations of the available data.
