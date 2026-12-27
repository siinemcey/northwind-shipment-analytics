# Northwind | Sales, Shipment & Operational Risk Analytics

**SQL Server · Power BI · Operations Analytics**  
Portfolio case study by **Sinem Ceylan**, Industrial Engineer and former Production Planning Manager.

## Business question

How can an operations team identify where shipment delays occur and prioritize orders for review **before they have been shipped**?

This project uses the Northwind sample database to connect descriptive sales and shipment analysis with a transparent, rule-based operational risk score. It was developed as a data analytics learning project, inspired by my production planning and ERP experience, not as a live deployment at a former employer.

## Results at a glance

| KPI | Result |
| --- | ---: |
| Total orders | 830 |
| Shipped orders | 809 |
| Late shipments | 37 |
| Unshipped orders | 21 |
| Overall late shipment rate (LSR) | **4.57%** |

**High and very-high-risk orders accounted for 54.1% of historical late shipments (20 of 37), while representing 34.1% of shipped orders (276 of 809).** The very-high-risk tier had a 14.81% observed LSR (4 of 27), approximately 3.24 times the overall LSR.

![Observed late shipment rate by risk tier, including denominators and overall baseline](assets/risk-tier-late-shipment-rate.png)

The results are from my recorded Northwind project outputs and management summary. The percentages and counts were reconciled when preparing this repository; the underlying SQL Server database was not rerun during the packaging review. The chart summarizes recorded results; it is not a Power BI screenshot.

## Project scope

- **24 SQL business questions:** shipment KPIs, yearly and country comparisons, order values, customer frequency, employee and carrier performance, product and category sales, discount patterns, freight and shipment duration, LiftScore, and operational risk scoring.
- **Four-page Power BI report:** shipment performance, sales and customer analysis, product and category performance, and order and logistics performance.
- **Decision-support prototype:** a pre-shipment score based on information available at order creation, evaluated against historical shipment outcomes.

## Analytical method

1. Define the order as the analytical grain and aggregate order lines before joining to orders where applicable.
2. Calculate KPIs with an explicit denominator: `LSR = late shipped orders / all shipped orders`. An order is late if `ShippedDate > RequiredDate`. This is a **shipment-timing** proxy; it is not a confirmed customer delivery date.
3. Segment results by year, country, carrier, employee, product/category and order value. In the original study, the order value cutoffs were 456, 943 and 1,885, chosen from the order value distribution and rounded for readability.
4. Build an interpretable risk score using planned time to the required date, order value and number of distinct products. Actual shipment dates are used to evaluate outcomes, never to assign points.
5. Compare historical outcomes across risk tiers; recommend monitoring actions rather than claiming causal effects or forecast accuracy.

### Operational risk score

| Feature | Original rule | Points |
| --- | --- | ---: |
| Plan window (days from OrderDate to RequiredDate) | 14 / 28 / 42 / other | 30 / 20 / 10 / 0 |
| Order amount | <456 / 456–<943 / 943–<1885 / ≥1885 | 2 / 4 / 6 / 8 |
| Distinct products | ≤1 / 2–3 / 4 / ≥5 | 0 / 3 / 6 / 10 |

The total determines the risk tier: low (≤20), medium (21–30), high (31–40) or very high (>40). These are project-specific, manually selected rules, not trained machine learning estimates or calibrated probabilities. Other planned lead times, missing fields and threshold stability should be reviewed before reuse.

| Risk tier | Orders | Shipped | Late | Observed LSR |
| --- | ---: | ---: | ---: | ---: |
| Low | 43 | 41 | 0 | 0.00% |
| Medium | 505 | 492 | 17 | 3.46% |
| High | 255 | 249 | 16 | 6.43% |
| Very high | 27 | 27 | 4 | 14.81% |
| **Total** | **830** | **809** | **37** | **4.57%** |

## From analysis to action

| Finding | Proposed operational action |
| --- | --- |
| Higher score tiers have higher observed LSR. | Review high/very-high-risk orders before shipment; use a checklist for material availability, preparation status and planned carrier. |
| 21 orders were not yet shipped. | Monitor unshipped orders separately by ageing and required date; do not silently include them in shipped-order LSR. |
| Original Q18 identifies 18 late out of 41 orders with freight above the median and an actual shipment duration above 15 days (43.90%). | Investigate the group retrospectively. Compare with other orders before interpreting freight as a risk factor; actual shipment duration is not a pre-shipment predictor. |

The proposed actions have not been implemented or measured as real operational improvements. Historical associations do not establish causation; the very-high-risk sample contains just 27 shipments. Evaluate the score on a different time period and establish an operational baseline before considering deployment.

## Power BI report

**[Download the interactive Power BI report](power-bi/Northwind_Professional.pbix)** · [Read the English Medium case study](https://medium.com/@siinemceylan/analyzing-shipment-delays-with-sql-and-power-bi-a-northwind-case-study-16f333650f84)

The portfolio edition contains the four redesigned report pages, 10 DAX measures, and an import-mode semantic model with embedded Northwind sample data. The original remote SQL connection was replaced with local embedded snapshots, so the PBIX can be opened and refreshed without access to the training server. Contact/address fields not needed for the analysis were cleared; standard sample employee names and analytical geographic fields remain. The owner opened and refreshed the redesigned report in Power BI Desktop, and the saved PBIX was independently inspected for source settings, embedded records and the core KPI counts. Monetary values use the sample data's units; no currency conversion was performed.

| Page | Focus |
| --- | --- |
| Shipment Performance | Order count, shipped orders, delayed orders, LSR, year/country/employee/carrier breakdowns |
| Sales & Customer Analysis | Revenue, average order value, customer revenue vs. order frequency, order value segments, monthly and annual sales |
| Product & Category Performance | Top products by revenue and quantity, category revenue and quantity, price-volume and discount views |
| Order & Logistics Performance | Order counts by country and employee, order value by year, freight and carrier performance |

## Repository structure

```text
sql/01_original_analysis.sql   # Original 24-question SQL coursework (Turkish comments)
sql/02_reviewed_key_queries.sql # Readable English key-query walkthrough, with safeguards
results/overall_kpis.csv        # Recorded KPI counts and calculated rate
results/risk_segments.csv       # Recorded risk-tier results
assets/risk-tier-late-shipment-rate.png
power-bi/Northwind_Professional.pbix # Offline interactive Power BI report
docs/validation-notes.md        # Reproduction limits, review notes and publication checks
scripts/plot_recorded_results.py # Optional AI-assisted chart helper (matplotlib)
```

## Reproduce the analysis

1. Install SQL Server and open SQL Server Management Studio (SSMS), or use an existing SQL Server instance. Microsoft's [Northwind sample database instructions](https://learn.microsoft.com/en-us/dotnet/framework/data/adonet/sql/linq/downloading-sample-databases) explain how to obtain and load the sample.
2. Connect to the Northwind database. The provided project uses `Orders`, `OrderDetails`, `Customers`, `Employees`, `Shippers`, `Products` and `Categories`. Some Northwind distributions use `[Order Details]` rather than `OrderDetails`; verify the table names and schema and adapt the references if necessary.
3. Execute `sql/01_original_analysis.sql` in sections to reproduce the original coursework. Use `sql/02_reviewed_key_queries.sql` for the selected, English-commented walkthrough; it creates a session-local temporary order-level table, not permanent tables.
4. Compare the counts with the CSVs in `results/`. Dataset versions and filters may produce different results. Inspect missing dates, unmatched order details and nonstandard lead times.
5. Download `power-bi/Northwind_Professional.pbix` and open it in a recent Power BI Desktop version. Use **Refresh** to recalculate the report from embedded sample data (no remote SQL server is required). Clear any filters and reconcile the headline KPIs with the SQL outputs.

A redacted sample-data snapshot is embedded in the public PBIX. The original server-connected PBIX and a full raw database export are not provided. See the [validation notes](docs/validation-notes.md).

## Project context

Developed during the Miuul Data Analytics Bootcamp. Original SQL and Power BI work: Sinem Ceylan. Repository documentation, presentation chart, separate reviewed-query walkthrough, and report layout/offline preparation were completed with AI-assisted editing from the existing project and recorded outputs.
