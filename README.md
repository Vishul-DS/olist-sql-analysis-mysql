# Olist E-Commerce Analysis with MySQL

<p>
  <img alt="MySQL 8+" src="https://img.shields.io/badge/MySQL-8.0%2B-4479A1?logo=mysql&logoColor=white">
  <img alt="Language SQL" src="https://img.shields.io/badge/Language-SQL-informational">
  <img alt="Dataset Olist on Kaggle" src="https://img.shields.io/badge/Dataset-Olist%20(Kaggle)-20BEFF?logo=kaggle&logoColor=white">
  <img alt="Project status" src="https://img.shields.io/badge/status-complete-brightgreen">
</p>

I analysed about 100,000 orders from a Brazilian online marketplace using only SQL in MySQL. I pretended to be the junior data analyst and tried to answer the four questions a manager would ask first: is the business growing, where does the money come from, are deliveries late (and does it matter), and do customers come back?


## Quick legend

| Word | Meaning |
|---|---|
| SQL | Structured Query Language, the language used to ask questions to a database |
| MySQL | The database program I used (version 8 or higher) |
| CSV | Comma-Separated Values, a plain text data file |
| CTE | Common Table Expression, a named mini-result written with `WITH ... AS (...)` |
| PK / FK | Primary Key (the unique ID of a row) / Foreign Key (a column that points to another table) |
| ER diagram | Entity-Relationship diagram, a picture of the tables and how they connect. `\|\|--o{` means "one to zero-or-many" |
| BRL | Brazilian Real, the currency in the data |
| AOV | Average Order Value, which is revenue divided by the number of orders |
| MoM | Month over Month |
| Q1 to Q12, C1 to C10 | The 12 analysis queries and the 10 data checks |
| Badges | The small coloured labels at the top: MySQL version, language, data source, project status |

## The problem

Olist is a marketplace where small Brazilian shops sell to customers all over the country. The data has every order, item, payment, delivery date and review. The manager's questions were:

1. How big is the business, and how is it growing?
2. Where does the money come from (categories, states, sellers, payment types)?
3. Do orders arrive on time, and do late orders make customers unhappy?
4. Do customers come back, and who are the best ones?

This is descriptive analysis. It says what happened and suggests what to do. It does not predict anything.

## The data

- Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle.
- About 100,000 orders from 2016 to 2018, in 8 related tables. A 9th file (geolocation) is not used.
- The CSV files are **not** in this repo. How to download them is in [`data/README.md`](data/README.md). Credit for the data belongs to Olist. Please check the licence on the Kaggle page.

```mermaid
erDiagram
    customers ||--o{ orders : places
    orders ||--o{ order_items : contains
    orders ||--o{ order_payments : "paid with"
    orders ||--o{ order_reviews : receives
    products ||--o{ order_items : "sold as"
    sellers ||--o{ order_items : sells
    category_translation ||--o{ products : names
```

Every table and column, and the traps hiding in this data, are explained in [`docs/data_and_query_guide.md`](docs/data_and_query_guide.md).

## What I did

1. Created the database and 8 tables with primary keys and indexes (`01`).
2. Loaded the CSV files with `LOAD DATA` and checked the row counts (`02`).
3. Ran 10 data checks before trusting any number: missing dates, duplicate reviews, orphan rows, missing categories (`03`).
4. Answered 12 business questions, from easy to advanced (`04`).
5. Added a view and read two `EXPLAIN` plans as a bonus (`05`).
6. Saved screenshots of the key results and wrote down what I found.

After loading, check C1 gave me these row counts, so I knew every file arrived:

![Row counts after loading](results/screenshots/c01_row_counts.png)

One rule is used in every query: **revenue = the sum of `order_items.price` for orders with status `delivered`.** I used `order_items` and not `order_payments` because one order can have several payment rows, and that would count the same order twice.

## Project structure

```text
olist-sql-analysis-mysql/
├── README.md
├── .gitignore
├── data/
│   └── README.md                          where to download the CSV files
├── sql/
│   ├── 01_create_database_and_tables.sql  the database and 8 tables
│   ├── 02_load_data.sql                   loads the CSV files
│   ├── 03_data_checks.sql                 10 data-quality checks
│   ├── 04_business_analysis.sql           the 12 business questions
│   └── 05_bonus_view_and_explain.sql      a view and EXPLAIN
└── results/
    ├── screenshots/                       pictures of the key results
    └── csv/                               result tables exported from Workbench
```

## How to run it

1. Install **MySQL 8.0 or higher** and **MySQL Workbench**.
2. Download the CSV files into the `data/` folder (see [`data/README.md`](data/README.md)).
3. Run the scripts in `sql/` in order: `01`, then `02`, then `03`.
4. For `02`, make a copy named `02_load_data.local.sql`, replace `YOUR_PATH` with the path of your data folder, and run the copy. The `.gitignore` keeps that copy off GitHub.
5. Run the queries in `04_business_analysis.sql` one at a time (click inside a query and press Ctrl+Enter).
6. Optional: run `05_bonus_view_and_explain.sql`.

## The 12 questions

| # | Question | Main SQL ideas |
|---|---|---|
| Q1 | How big is the business? | JOIN, `COUNT(DISTINCT)`, `SUM` |
| Q2 | What happens to orders? | `GROUP BY`, window `SUM() OVER ()` |
| Q3 | How does revenue change month by month? | CTE, `LAG`, running total |
| Q4 | Which categories earn the most? | `LEFT JOIN`, `COALESCE`, share of total |
| Q5 | Which states bring the most revenue? | multi-table JOIN, share of total |
| Q6 | Who are the top sellers, and are their customers happy? | CTE, `HAVING`, no double counting |
| Q7 | How do customers pay? | `GROUP BY`, `AVG` |
| Q8 | Where are deliveries slow or late? | `DATEDIFF`, `CASE WHEN` |
| Q9 | Do late deliveries lower review scores? | `CASE WHEN`, CTE |
| Q10 | Do customers come back? | CTE, `CASE WHEN`, `customer_unique_id` |
| Q11 | How much revenue comes from the best customers? | `NTILE`, chained CTEs |
| Q12 | What is the top category in each state? | `ROW_NUMBER() OVER (PARTITION BY ...)` |

## Results

| Metric | Value |
|---|---|
| Period covered | 09/2016 to 10/2018 |
| Delivered orders analysed | 96,478 |
| Unique customers | 93,358 |
| Product revenue (BRL) | 13,221,498.11 |
| Average order value (BRL) | 137.04 |

![Headline numbers](results/screenshots/q01_headline_numbers.png)

### 1. Growth and seasonality

Revenue peaked in  11/2017 at 1,000,000 BRL. I think the reason is seasonal sale. The first and last months of the data are incomplete, so I ignored their growth percentages.

![Monthly revenue](results/screenshots/q03_monthly_revenue.png)

### 2. Where the money comes from

The top 3 categories are health_beauty, watches_gifts, bed_bath_table and together they bring 25.89 % of revenue. The top state is SP with 38.33% of revenue.

![Top categories](results/screenshots/q04_top_categories.png)

### 3. How customers pay

The most used payment type is credit_card with 73.92 % of all payments.

### 4. Delivery and customer happiness

Late orders get an average review of 2.57 against 4.29 for orders that arrive on time. About 7.9 % of the delivered orders that have a review arrive late. The slowest states are MG, PR, SP. This is a link, not proof that lateness causes the low score.

![Late vs on-time reviews](results/screenshots/q09_late_vs_ontime.png)

### 5. Customer loyalty and value

97 % of customers ordered only once. The top 20% of customers bring 56.62% of revenue.

![Repeat customers](results/screenshots/q10_repeat_customers.png)

## What I would suggest

1. Late orders score 2.57 against 4.29 for on-time orders, so I would show customers more realistic delivery dates, starting with the slowest states PI, MA, AL.
2. 97% of customers buy only once, so I would test a follow-up offer after their first delivered order to bring them back.
3. The top 3 categories health_beauty, watches_gifts,bed_bath_table bring 25.89% of revenue and SP brings 38.33 %, so I would focus marketing and seller recruitment on them first.

## Data problems I found and what I did about them

| Problem | What I did |
|---|---|
| `customer_id` changes with every order | Counted people with `customer_unique_id` |
| One order has many item rows | Used `COUNT(DISTINCT order_id)` and took revenue from `order_items` only |
| Some orders have more than one review | Averaged the reviews per order in a CTE before joining |
| 8 delivered orders have no delivery date | Left them out of the delivery-time queries |
| 610 products have no category, and a few categories have no English name | Used `LEFT JOIN` with `COALESCE` so they stay in the totals |
| The first and last months are incomplete | Did not read too much into their growth numbers |

## Limits

- It shows links, not causes. Late delivery and low reviews go together, but I cannot prove one causes the other.
- Only delivered orders count as revenue. There are no costs in the data, so no profit.
- The data is from 2016 to 2018, in BRL, with no adjustment for inflation.

## What I learned

- Look at the data and understand what one row means before writing any analysis.
- Joining a one-to-many table quietly repeats rows and inflates totals. This was the biggest lesson.
- CTEs make a long query readable, and window functions answer "compared with the previous row or the rest of the group" questions that `GROUP BY` cannot.
- A query result is only useful when I can say what it means and what to do about it.

## Next steps

- Add foreign keys and compare query speed with `EXPLAIN`.
- Put the main report into a stored procedure.
- Group customers by recency, frequency and spend (RFM) using window functions.

## About this project

I built this to learn SQL and to have something real to talk about in interviews.

Data: [Olist, via Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

**VISHUL KAUSHIK** · [LinkedIn](https://www.linkedin.com/in/vishul-kaushik-523a70425/) · [GitHub](https://github.com/Vishul-DS)

