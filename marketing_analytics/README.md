# Customer Segmentation & Retention Analysis

Which customers should a retailer spend its retention budget on? I used SQL to segment 5,878 customers of a UK online retailer by purchasing behavior, built a Tableau dashboard to compare the segments, and modeled what improved retention could be worth.

**Tools:** SQL (SQLite), Tableau, spreadsheet modeling
**Methods:** data cleaning, RFM (Recency, Frequency, Monetary) segmentation, scenario analysis

![Tableau dashboard comparing customer segments](dashboard.png)

## Key findings

- **Champions drive most of the revenue.** They are 21.6% of customers but generate 67.8% of revenue.
- **At Risk customers are worth re-engaging.** They are 12.0% of customers and 8.7% of revenue, with a median of 367 days since their last purchase.
- **Lost customers are numerous but low in value.** They are 28.0% of customers and only 4.2% of revenue.

| Segment | Customers | % of customers | % of revenue | Average spend | Median spend |
|---|---:|---:|---:|---:|---:|
| Champions | 1,269 | 21.6% | 67.8% | £9,318 | £4,028 |
| Loyal Customers | 1,336 | 22.7% | 15.5% | £2,024 | £1,175 |
| New Customers | 504 | 8.6% | 2.4% | £842 | £385 |
| Potential Loyalists | 419 | 7.1% | 1.3% | £536 | £379 |
| At Risk | 706 | 12.0% | 8.7% | £2,160 | £1,160 |
| Lost | 1,644 | 28.0% | 4.2% | £443 | £296 |

Average spend is well above the median in every segment because a small number of customers spend far more than the rest.

## Recommendations

1. **Protect Champions first** with loyalty initiatives and personalized engagement.
2. **Target At Risk customers next.** They have an established purchase history but have not bought recently.
3. **Test before investing in Lost customers.** Run a small win-back campaign and stop if it does not pay for itself.
4. **Measure with control groups** to separate the revenue a campaign adds from purchases that would have happened anyway.

## Potential financial impact

I estimated the revenue protected if 2%, 5%, or 10% of the customers in each segment were retained or won back, assuming each one spends the segment's two-year average.

| Segment | 2% | 5% | 10% |
|---|---:|---:|---:|
| Champions | £236K | £591K | £1.18M |
| At Risk | £30K | £76K | £152K |
| Lost | £15K | £36K | £73K |
| **Total** | **£282K** | **£704K** | **£1.41M** |

At an assumed 35% gross margin, the 5% scenario protects about £246K in gross profit. That is the most the business could spend on the program over two years and still break even. The [full report](Customer_Segmentation_Retention%20Analysis.pdf) also covers 20% and 50% margins.

## Approach

**1. Clean the data.** The two yearly tables overlap, so combining them directly would have counted 22,523 rows twice. I kept each overlapping invoice once, then removed rows with no customer ID, cancelled orders, and rows with a quantity or price of zero or less.

**2. Build one row per customer.** Some customers had ordered from more than one country, which created duplicate rows. I assigned each customer their most recent country.

**3. Score each customer from 1 to 5** on three measures:

| Measure | Definition | Scoring |
|---|---|---|
| Recency | Days from last purchase to 9 December 2011 | Quintiles, with the most recent scoring 5 |
| Frequency | Number of distinct invoices | Fixed cutoffs: 1, 2, 3–4, 5–8, and 9+ orders |
| Monetary | Total spend | Quintiles, with the highest scoring 5 |

I used fixed cutoffs for Frequency because 44% of customers placed only one or two orders. Quintiles would have given different scores to customers with the same number of orders.

**4. Assign segments** using these rules, applied in order:

| Segment | Rule |
|---|---|
| Champions | R ≥ 4, F ≥ 4, M ≥ 4 |
| Loyal Customers | R ≥ 3, F ≥ 3 |
| New Customers | R ≥ 4, F ≤ 2 |
| At Risk | R ≤ 2, F ≥ 3 |
| Lost | R ≤ 2, F ≤ 2 |
| Potential Loyalists | All remaining customers |

## Limitations

- The 2%, 5%, and 10% scenarios are illustrations, not forecasts, and the gross margins are assumed because the dataset has no cost data.
- The model assumes these customers would otherwise have stopped buying entirely, which may overstate the impact.
- Using average spend also pushes the estimates up, since a few very large customers raise the average.
- "New Customers" means recent buyers with one or two orders. Some may have first purchased earlier in the period.

## Repository contents

| File | Description |
|---|---|
| [`rfm_analysis.sql`](rfm_analysis.sql) | Data cleaning, RFM scoring, and segmentation |
| [`rfmscored.csv`](rfmscored.csv) | Final scores and segment for each customer |
| [`MarketingAnalyticsFinal.twbx`](MarketingAnalyticsFinal.twbx) | Tableau dashboard (download to open) |
| [`Customer_Segmentation_Retention Analysis.pdf`](Customer_Segmentation_Retention%20Analysis.pdf) | Full written report |

**To reproduce the analysis:** download the dataset from the link below and save each of the workbook's two sheets as a CSV, with dates in `M/D/YY` format. Import them into SQLite as `online_retail_II2009_2010` and `online_retail_II2010_2011`, then run `rfm_analysis.sql`.

## Data source and references

This project uses the [Online Retail II dataset](https://archive.ics.uci.edu/dataset/502/online+retail+ii) from the UCI Machine Learning Repository. It contains the transactions of a UK-based online gift-ware retailer from 1 December 2009 to 9 December 2011. Many of the retailer's customers are wholesalers.

**Dataset**

> Chen, D. (2012). *Online Retail II* [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D

**Related research using RFM segmentation in online retail**

> Chen, D., Sain, S. L., & Guo, K. (2012). Data mining for the online retail industry: A case study of RFM model-based customer segmentation using data mining. *Journal of Database Marketing & Customer Strategy Management, 19*(3), 197–208. https://doi.org/10.1057/dbm.2012.17

The dataset is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The raw data is not included here. `rfmscored.csv` is derived from it: I cleaned the transactions, aggregated them by customer, and added scores and segments.

## Author

**James Pan** · [LinkedIn](https://www.linkedin.com/in/james-pan-b1a109197/) · [More projects](https://github.com/JamesP629/jamespan-projects)
