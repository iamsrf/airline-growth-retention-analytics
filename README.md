# airline-growth-retention-analytics
Power BI analysis of loyalty churn and booking campaign efficiency (Python, MySQL, DAX)
# Airline Growth & Retention Analytics

An end-to-end commercial analytics project examining loyalty member attrition, booking channel conversion, and paid acquisition efficiency across two airline datasets. 

Working in aviation operations, I have seen firsthand how much effort goes into winning a passenger's trust—and how quietly high-value flyers can slip away if commercial teams aren't watching the right signals. I built this project as my Google Data Analytics capstone to answer two practical questions for a commercial airline team:
1. **Which loyalty members are churning, and how much value are we losing?**
2. **Which routes, booking channels, and marketing campaigns are actually converting passengers and paying for themselves?**

---

## Executive Summary (TL;DR)

* **High-value churn matches overall churn:** Out of **16,737** loyalty members, **12.3%** churned. Top-quartile CLV members churn at almost the exact same rate (**12.4%**), showing that attrition is not limited to occasional flyers.
* **Geographic concentration:** Nearly **80% of lost high-value flyers** (415 out of 519) sit in just three provinces: **Ontario (170)**, **British Columbia (129)**, and **Quebec (116)**.
* **Mobile checkout friction:** Overall booking conversion across 50,000 attempts is **15.0%**, but web converts at **15.5%** while mobile lags at **10.8%**—a 4.7-percentage-point drop-off.
* **Marketing spend imbalance:** **Email CRM** is the only paid channel delivering a positive return (**2.98x ROAS**, **$76.56 CAC**). **Meta Ads (0.94x)** and **Paid Search (0.79x)** both return less in ancillary revenue than they cost.

---

## Datasets & Tech Stack

| Dataset | Grain | Records | Primary Use |
| :--- | :--- | :--- | :--- |
| **Northern Lights Air Loyalty Data** | One row per member (`Loyalty Number`) | 16,737 members | Churn & CLV Retention Dashboard |
| **British Airways Booking Data** | One row per booking attempt | 50,000 bookings | Funnel & Campaign Growth Dashboard |

* **Python (Pandas / Jupyter):** Data cleaning, null handling, and rolling up monthly member logs to a clean member-level table.
* **MySQL:** Exploratory aggregations, route conversion filtering, and KPI validation.
* **Power BI (DAX):** Interactive two-page report (*Retention* and *Booking Growth*).
* **Hyperagent AI Analyst:** Built a custom verification agent grounded on the source files that independently reproduced the headline KPIs and properly declined out-of-scope prompts.

---

## Key Analytical Decisions

Real-world datasets rarely give you clean averages out of the box. A few deliberate choices shaped this analysis:

* **Deduplicating to member grain:** Monthly activity records were rolled up to one row per `Loyalty Number` before calculating headcounts or average CLV so frequent flyers wouldn't double-count.
* **Aggregate ratios over row averages:** Conversion (`completed bookings / total bookings`), CAC (`total spend / completed bookings`), and ROAS (`ancillary revenue / total spend`) were calculated from summed totals rather than averaging pre-computed row percentages.
* **Dropping misleading pre-populated columns:** The raw booking file included `cac_estimate` and `roas` columns, but `cac_estimate` was only filled for completed bookings. Averaging it ignored wasted ad spend on incomplete bookings and understated true acquisition costs, so both columns were excluded.
* **Leaving organic channels null:** Direct and Organic channels have zero ad spend; their CAC and ROAS were kept blank rather than `0` so they wouldn't skew paid averages.
* **100-booking threshold for route rankings:** Low-volume city pairs were filtered out of route conversion rankings to avoid misleading 0% or 100% conversion spikes.
* **High-value threshold:** Defined as top-quartile Customer Lifetime Value (**CLV ≥ $8,940.58**).

---

## Campaign Efficiency Breakdown

| Campaign Channel | Total Spend | Completed Bookings | CAC | ROAS |
| :--- | :---: | :---: | :---: | :---: |
| **Email CRM** | $120,204 | 1,570 | $76.56 | **2.98x** |
| **Meta Ads** | $475,570 | 1,850 | $257.06 | 0.94x |
| **Paid Search** | $677,655 | 2,267 | $298.92 | 0.79x |
| **Total Paid** | **$1,273,429** | **5,687** | **$223.92** | **1.05x** |

While blended paid ROAS clears break-even at **1.05x**, Email CRM is carrying the entire portfolio—both paid social and paid search are operating below `1.0x`.

---

## Recommendations

1. **Prioritize win-back outreach in Ontario, BC, and Quebec:** Focus retention campaigns on high-value members in these three provinces first, where the largest share of lost CLV is concentrated.
2. **Shift budget toward Email CRM while auditing paid media:** Scale CRM lifecycle campaigns where unit economics are proven, and audit audience targeting and keyword quality on Meta Ads and Paid Search before adding spend.
3. **Audit the mobile booking funnel:** Walk through search, seat selection, and payment steps on mobile devices to identify where mobile users drop off compared to desktop web.

---

## Caveats & Next Steps

* **Synthetic marketing fields:** Campaign spend and ancillary revenue are synthetically modeled, so results validate the measurement framework rather than actual airline financials.
* **Ancillary revenue only:** Base ticket fares are excluded from the booking dataset, making ROAS a conservative directional indicator.
* **Next steps:** Calculate relative churn *rates* by province (not just raw counts), isolate ROAS strictly to completed bookings, and validate how `tenure_months` is defined across active vs. churned accounts.

---

## Repository Structure

```text
├── notebooks/
│   └── airline_data_cleaning.ipynb    # Python cleaning & member-level aggregation
├── sql/
│   └── airline_kpi_queries.sql        # MySQL validation & funnel queries
├── dashboard/
│   └── airline_growth_retention.pbix  # Power BI report (Retention & Booking Growth)
├── docs/
│   └── ops_brief.pdf                  # Executive Operations Brief
└── README.md
