# Data folder

**Legend:** *CSV* = Comma-Separated Values, a plain text data file. *Kaggle* = a website that hosts public datasets. *Olist* = the Brazilian online marketplace that published this data. *PK* = primary key (unique ID of a row).

The dataset is **not stored in this repository**. It is large and belongs to Olist. Download it yourself and place the CSV files in this folder.

## Where to download

**Brazilian E-Commerce Public Dataset by Olist** (Kaggle)

1. Open: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
2. Sign in (a free Kaggle account is enough).
3. Click **Download** and unzip the file.
4. Copy the CSV files into this `data/` folder.

Please check the licence shown on the Kaggle page before reusing the data, and credit Olist.

## Files you need (8 of the 9)

| File | Loaded into table |
|---|---|
| `olist_customers_dataset.csv` | `customers` |
| `olist_orders_dataset.csv` | `orders` |
| `olist_order_items_dataset.csv` | `order_items` |
| `olist_order_payments_dataset.csv` | `order_payments` |
| `olist_order_reviews_dataset.csv` | `order_reviews` |
| `olist_products_dataset.csv` | `products` |
| `olist_sellers_dataset.csv` | `sellers` |
| `product_category_name_translation.csv` | `category_translation` |

`olist_geolocation_dataset.csv` is **not used** in this project: it has no unique key and the questions here do not need it.

## Important

- Do **not** open a CSV in Excel and click Save. Excel can change dates and hidden characters, and loading may fail. Viewing is fine; close without saving.
- The `.gitignore` file stops the CSV files from being uploaded to GitHub by mistake.
