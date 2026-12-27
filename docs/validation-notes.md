# Validation, definitions and publication checklist

## Evidence and checks

- Original input files: `SQL PROJECT-SINEMCEYLAN.sql` (24 numbered business questions) and `Sinem Ceylan-Northwind.pbix` (four page definitions, verified in the file archive). The original SQL was copied byte-for-byte into this repository; the original PBIX is retained separately and not included in this public release pending the checks below.
- The source KPI and risk-tier counts were recorded in the project document **Northwind_Yonetici_Ozeti(1).docx**, dated 12 October 2026, and the original SQL comments in Q18, Q20 and Q24 supply additional reported results.
- Arithmetic checks: tier totals sum to 830 orders, 809 shipped, 37 late and 21 unshipped. Recomputed tier rates match the documented rounded values. The rate denominators are shipped orders. High/very-high combined = 276 shipped and 20 late; 20/37 = 54.05%; 276/809 = 34.12%; 4/27 divided by 37/809 = 3.239.
- The Power BI archive passed structural checks and the page titles were read. The compressed semantic model and actual visual outputs were **not** rendered or independently queried here; Power BI Desktop and the SQL Server dataset are needed for that validation.
- The reviewed key-query walkthrough is provided separately from the original work. It received a static logic review; it has not been executed on SQL Server in this environment. Its outputs on a local dataset must be reconciled with the recorded results before making new quantitative claims.

## Review findings

1. Several original LSR divisions do not guard against a zero shipped-order count. The selected reviewed queries use `NULLIF` so the rate remains undefined instead of failing when the denominator is zero.
2. `OrderDetails` has multiple rows per order. The reviewed walkthrough builds one order-level row per OrderID before computing counts or rates. Product/category and discount analyses may overlap because an order may contain multiple categories or discount levels; these groups must not be summed to the overall order count.
3. The original Q8 first-order analysis joins on the earliest date and divides each status count by the count of all first-order status records. It can count a customer twice on tied dates, and this status distribution is not precisely an LSR when unshipped orders exist. The reviewed query uses `ROW_NUMBER` ordered by date and ID, then divides late shipped first orders by shipped first orders.
4. Original Q12 mentions sales by discount in its question but its final output principally contains order counts and LSR, not sales. The reviewed optional query includes net line sales by discount and distinct order counts within each band; an order can appear in several discount bands.
5. Original Q4/Q20/Q22–24 use fixed, rounded order-value cutoffs. They are faithful to the project dataset, not universal business rules; recompute cutoffs and examine their sensitivity for another dataset.
6. Original Q13 uses an integer-day expression in `AVG`, which can truncate the fractional part in T-SQL. The reviewed freight/duration breakdown casts the day count to a decimal for its average. This can give a slightly different displayed mean than the recorded integer-day result.
7. Risk score points were manually assigned. The original rule awards 0 plan-window points for every value other than 14, 28 or 42 days. The reviewed query retains this rule for documented reproduction, separately flags unusual lead-time values, and labels incomplete score inputs as `Unknown` instead of silently assigning very-high risk.
8. Actual shipment outcome and shipment duration are evaluation/retrospective attributes, not pre-shipment score inputs. This reduces direct outcome leakage but does **not** prove that the hand-selected weights generalize to future orders.

## Publication and reproduction checklist

- Open the PBIX locally and verify that imported records are from the Northwind sample dataset only. Inspect Power Query **Data source settings** and M queries for personal/company server names, private paths, tokens or confidential information. The binary model cannot be fully audited here. If any issue is found, remove sensitive source settings or make a safe sample report copy, then export or upload that copy. Do not upload former-employer data.
- Run the reviewed queries and reconcile the results with SQL Q23–24. If the counts differ, document why rather than overwriting the recorded results blindly.
- If possible, export or capture all four report pages in Power BI Desktop and add authentic screenshots to `assets/`. The current chart is based on the documented risk-tier counts, not a screenshot; do not label it as one.
- Confirm attribution and any bootcamp/course material sharing permissions. The project SQL was supplied by Sinem; no separate Microsoft dataset export is included. Decide whether to include an explicit license for your own code after checking any applicable course terms.
- After publication, open the public repository link in a signed-out browser to ensure the README, chart and SQL are reachable. Add the verified link to the Medium draft, CV and LinkedIn rather than inserting a guessed URL.
