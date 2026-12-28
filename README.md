# Data Analysis of 1.04M App Reviews: Orders Marked "Delivered" but Never Received

![A phone says Delivered, but the parcel on the doormat is only an outline](images/thumbnail.png)

**Read it:** [13-page report (PDF)](Delivery_Proof_SQL_Analysis.pdf). **Dashboard:** download `docs/index.html` and open it in a browser.

**Question:** when a shopping or food app says an order was delivered, how often do unhappy reviewers say it never came, and what do they say about the proof?

**Main results**
- 2,133 of 91,548 delivery complaints dispute a "delivered" order, or 23.3 per 1,000.
- Amazon's rate is 5.6 times Flipkart's, and 5.2 times once review length is made equal.
- The gap narrows over time: 10.9 times in April, 3.1 in September, as Flipkart's rate rises.
- Disputes mention prepaid orders 4 times as often as other delivery complaints of the same length.
- 11% mention an OTP. App updates and repeat problems show no clear link.

## Files
| File | What it does |
|---|---|
| `sql/01_clean.sql` | Loads the raw files, removes blanks and duplicates |
| `sql/02_flag.sql` | Flags delivery complaints and disputes |
| `sql/03_questions.sql` | Nine business questions |
| `docs/index.html` | Interactive dashboard |
| `run_all.py` | Runs all the SQL with DuckDB |
| `data/power_bi_data.csv` | Summary table by app, month and star rating (240 rows) |
| `data/coded_sample_200.csv` | Labels for 200 OTP reviews (ids only) |
| `data/results.json` | Every query result |

## Run it
1. Clone https://github.com/Adithya-Monish-Kumar-K/ba-capstone-app-reviews (it collected the reviews; I did not).
2. `pip install duckdb`
3. `python run_all.py path/to/ba-capstone-app-reviews/data/raw`

## How accurate is the rule?
- **Right matches:** 94 of 100 fresh matches (95% range 88% to 97%).
- **Real cases found:** roughly 8 in 10 (range about 7 to 9). Estimated from 120 skipped reviews, read on the version just before the last small fix.
- The first version found only about 6 in 10.

## Build the dashboard in Power BI Desktop (Windows)
1. Home > Get data > Text/CSV > `data/power_bi_data.csv` > Load.
2. Add this measure: `Disputes per 1000 = DIVIDE(SUM(power_bi_data[disputed]), SUM(power_bi_data[delivery_complaints])) * 1000`
3. Add slicers for `app`, `domain` and `month`.
4. Add cards for total `reviews`, `delivery_complaints`, `disputed` and `Disputes per 1000`.
5. Add a bar chart (`app` by `Disputes per 1000`) and a column chart (`month` by `Disputes per 1000`).
6. Check: with no filters, the cards should show 1,038,975, 91,548, 2,133 and 23.3.

## Limits
Reviews are claims, not verified events. There are no order counts, so this shows how often reviewers raise a problem, not how often deliveries fail. The labels and accuracy checks were read with AI help and need a second human check. The source project states no licence, so no review text is copied here.
