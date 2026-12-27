/*
Northwind | Sales, Shipment & Operational Risk Analytics
Original project: Sinem Ceylan (SQL Server).

This separate, AI-assisted review is a readable walkthrough of selected
questions from the original 24-question analysis. Original rules are retained
where indicated and safeguards/optional corrections are called out explicitly.
It has been statically reviewed, not executed against the original SQL Server.

Run in a Northwind database from one SSMS session. Adapt dbo.OrderDetails
to dbo.[Order Details] if your Northwind distribution uses that table name.
Only a local temporary table is created; no permanent data is changed.
*/

SET NOCOUNT ON;

-- Order grain: aggregate lines once before joining to Orders.
IF OBJECT_ID('tempdb..#OrderBase') IS NOT NULL DROP TABLE #OrderBase;

;WITH OrderItems AS (
    SELECT
        OrderID,
        SUM(CAST(UnitPrice AS decimal(19,4)) * Quantity *
            (1 - CAST(Discount AS decimal(9,6)))) AS OrderAmount,
        COUNT(DISTINCT ProductID) AS ProductCount
    FROM dbo.OrderDetails
    GROUP BY OrderID
)
SELECT
    o.OrderID, o.CustomerID, o.EmployeeID, o.ShipVia, o.ShipCountry,
    o.OrderDate, o.RequiredDate, o.ShippedDate, o.Freight,
    i.OrderAmount, i.ProductCount,
    DATEDIFF(day, o.OrderDate, o.RequiredDate) AS PlannedDays,
    DATEDIFF(day, o.OrderDate, o.ShippedDate) AS ActualShipmentDays,
    CASE WHEN o.ShippedDate IS NOT NULL THEN 1 ELSE 0 END AS IsShipped,
    CASE WHEN o.ShippedDate > o.RequiredDate THEN 1 ELSE 0 END AS IsLate,
    CASE
        WHEN i.OrderAmount IS NULL THEN 'Unknown'
        WHEN i.OrderAmount < 456 THEN '1 - Low'
        WHEN i.OrderAmount < 943 THEN '2 - Medium'
        WHEN i.OrderAmount < 1885 THEN '3 - High'
        ELSE '4 - Very high'
    END AS OrderValueSegment
INTO #OrderBase
FROM dbo.Orders AS o
LEFT JOIN OrderItems AS i ON i.OrderID = o.OrderID;

-- Data quality checks before comparing recorded outcomes. Do not infer that
-- missing required dates mean on-time shipment; investigate these records.
SELECT
    COUNT(*) AS OrderRows,
    COUNT(DISTINCT OrderID) AS DistinctOrders,
    SUM(CASE WHEN OrderDate IS NULL THEN 1 ELSE 0 END) AS MissingOrderDate,
    SUM(CASE WHEN RequiredDate IS NULL THEN 1 ELSE 0 END) AS MissingRequiredDate,
    SUM(CASE WHEN IsShipped = 1 AND RequiredDate IS NULL THEN 1 ELSE 0 END) AS ShippedMissingRequiredDate,
    SUM(CASE WHEN OrderAmount IS NULL OR ProductCount IS NULL THEN 1 ELSE 0 END) AS MissingItems,
    SUM(CASE WHEN PlannedDays IS NOT NULL AND PlannedDays NOT IN (14, 28, 42) THEN 1 ELSE 0 END) AS NonstandardPlannedWindows
FROM #OrderBase;

-- Q1. Shipment performance KPI. LSR is a ratio, not a percentage value.
-- Denominator mirrors the original shipped-order definition. Missing required
-- dates are flagged above and need checking before using the KPI in production.
SELECT
    COUNT(*) AS TotalOrders,
    SUM(IsShipped) AS ShippedOrders,
    SUM(IsLate) AS LateOrders,
    SUM(1 - IsShipped) AS UnshippedOrders,
    1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS LateShipmentRate
FROM #OrderBase;

-- Q2. Order-year performance.
SELECT YEAR(OrderDate) AS OrderYear,
       COUNT(*) AS TotalOrders,
       SUM(IsShipped) AS ShippedOrders,
       SUM(IsLate) AS LateOrders,
       1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS LateShipmentRate
FROM #OrderBase
GROUP BY YEAR(OrderDate)
ORDER BY OrderYear;

-- Q3. Shipment country performance (always show denominators).
SELECT ShipCountry,
       COUNT(*) AS TotalOrders,
       SUM(IsShipped) AS ShippedOrders,
       SUM(IsLate) AS LateOrders,
       1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS LateShipmentRate
FROM #OrderBase
GROUP BY ShipCountry
ORDER BY LateShipmentRate DESC, ShippedOrders DESC;

-- Q8. Review correction: deterministic first order for each customer.
-- The original query reported the share of all first-order status records.
-- This query measures LSR among shipped first orders and avoids same-date ties.
;WITH FirstOrders AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY CustomerID ORDER BY OrderDate, OrderID
    ) AS OrderSequence
    FROM #OrderBase
    WHERE CustomerID IS NOT NULL AND OrderDate IS NOT NULL
)
SELECT COUNT(*) AS CustomersWithDatedOrders,
       SUM(IsShipped) AS ShippedFirstOrders,
       SUM(IsLate) AS LateFirstOrders,
       SUM(1 - IsShipped) AS UnshippedFirstOrders,
       1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS FirstOrderLSR
FROM FirstOrders
WHERE OrderSequence = 1;

-- Q12. Optional correction: net line revenue and order-based LSR by discount.
-- Orders containing different discounts can appear in multiple groups. The
-- grouped order counts are not additive across discount rates.
SELECT
    od.Discount AS DiscountRate,
    SUM(CAST(od.UnitPrice AS decimal(19,4)) * od.Quantity *
        (1 - CAST(od.Discount AS decimal(9,6)))) AS NetSales,
    COUNT(DISTINCT b.OrderID) AS Orders,
    COUNT(DISTINCT CASE WHEN b.IsShipped = 1 THEN b.OrderID END) AS ShippedOrders,
    COUNT(DISTINCT CASE WHEN b.IsLate = 1 THEN b.OrderID END) AS LateOrders,
    1.0 * COUNT(DISTINCT CASE WHEN b.IsLate = 1 THEN b.OrderID END)
        / NULLIF(COUNT(DISTINCT CASE WHEN b.IsShipped = 1 THEN b.OrderID END), 0) AS LateShipmentRate
FROM dbo.OrderDetails AS od
JOIN #OrderBase AS b ON b.OrderID = od.OrderID
GROUP BY od.Discount
ORDER BY DiscountRate;

-- Q14 / Q21. Carrier-level performance and difference from the overall LSR.
;WITH Overall AS (
    SELECT 1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS OverallLSR
    FROM #OrderBase
), Carrier AS (
    SELECT ShipVia, COUNT(*) AS Orders, SUM(IsShipped) AS ShippedOrders,
           SUM(IsLate) AS LateOrders, AVG(CAST(Freight AS decimal(19,4))) AS AverageFreight,
           1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS CarrierLSR
    FROM #OrderBase
    GROUP BY ShipVia
)
SELECT c.ShipVia, s.CompanyName, c.Orders, c.ShippedOrders, c.LateOrders,
       c.AverageFreight, c.CarrierLSR, o.OverallLSR,
       100.0 * (c.CarrierLSR - o.OverallLSR) AS LSRDifferencePercentagePoints
FROM Carrier AS c
LEFT JOIN dbo.Shippers AS s ON s.ShipperID = c.ShipVia
CROSS JOIN Overall AS o
ORDER BY CarrierLSR DESC;

-- Q18. Retrospective high-freight / long-duration cohort.
-- The actual shipment duration is an outcome-side attribute, not a feature
-- for risk scoring before shipment. The mean duration uses decimal arithmetic.
;WITH MedianFreight AS (
    SELECT DISTINCT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Freight)
           OVER () AS MedianFreight
    FROM #OrderBase
    WHERE Freight IS NOT NULL
)
SELECT COUNT(*) AS Orders,
       AVG(CAST(b.Freight AS decimal(19,4))) AS MeanFreight,
       AVG(CAST(b.ActualShipmentDays AS decimal(10,2))) AS MeanShipmentDays,
       SUM(b.IsShipped) AS ShippedOrders,
       SUM(b.IsLate) AS LateOrders,
       1.0 * SUM(b.IsLate) / NULLIF(SUM(b.IsShipped), 0) AS LateShipmentRate
FROM #OrderBase AS b
CROSS JOIN MedianFreight AS m
WHERE b.Freight > m.MedianFreight AND b.ActualShipmentDays > 15;

-- Q4 / Q20. Risk lift by order value segment. Ratios (not percentages).
;WITH Overall AS (
    SELECT 1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS OverallLSR
    FROM #OrderBase
), Segments AS (
    SELECT OrderValueSegment, COUNT(*) AS Orders,
           SUM(IsShipped) AS ShippedOrders, SUM(IsLate) AS LateOrders,
           1.0 * SUM(IsLate) / NULLIF(SUM(IsShipped), 0) AS SegmentLSR
    FROM #OrderBase
    GROUP BY OrderValueSegment
)
SELECT s.*, o.OverallLSR, s.SegmentLSR / NULLIF(o.OverallLSR, 0) AS LiftScore
FROM Segments AS s
CROSS JOIN Overall AS o
ORDER BY OrderValueSegment;

-- Q23. Risk score based on three pre-shipment features ONLY. Fixed score
-- thresholds are retained from the original; unknown inputs are labelled
-- separately to avoid silently mapping incomplete data to very-high risk.
IF OBJECT_ID('tempdb..#RiskScores') IS NOT NULL DROP TABLE #RiskScores;

;WITH FeaturePoints AS (
    SELECT OrderID, PlannedDays, OrderAmount, ProductCount,
        CASE WHEN PlannedDays IS NULL THEN NULL
             WHEN PlannedDays = 14 THEN 30
             WHEN PlannedDays = 28 THEN 20
             WHEN PlannedDays = 42 THEN 10 ELSE 0 END AS PlanWindowPoints,
        CASE WHEN OrderAmount IS NULL THEN NULL
             WHEN OrderAmount < 456 THEN 2
             WHEN OrderAmount < 943 THEN 4
             WHEN OrderAmount < 1885 THEN 6 ELSE 8 END AS OrderValuePoints,
        CASE WHEN ProductCount IS NULL THEN NULL
             WHEN ProductCount <= 1 THEN 0
             WHEN ProductCount <= 3 THEN 3
             WHEN ProductCount <= 4 THEN 6 ELSE 10 END AS ProductDiversityPoints,
        CASE WHEN PlannedDays IS NULL OR PlannedDays NOT IN (14, 28, 42)
             THEN 1 ELSE 0 END AS ReviewPlanWindow
    FROM #OrderBase
), Scores AS (
    SELECT *, PlanWindowPoints + OrderValuePoints + ProductDiversityPoints AS OperationalRiskScore
    FROM FeaturePoints
)
SELECT *,
       CASE WHEN OperationalRiskScore IS NULL THEN '0 - Unknown'
            WHEN OperationalRiskScore <= 20 THEN '1 - Low'
            WHEN OperationalRiskScore <= 30 THEN '2 - Medium'
            WHEN OperationalRiskScore <= 40 THEN '3 - High'
            ELSE '4 - Very high' END AS RiskTier
INTO #RiskScores
FROM Scores;

SELECT OrderID, PlannedDays, OrderAmount, ProductCount, PlanWindowPoints,
       OrderValuePoints, ProductDiversityPoints, OperationalRiskScore,
       RiskTier, ReviewPlanWindow
FROM #RiskScores
ORDER BY OperationalRiskScore DESC, OrderID;

-- Q24. Join realized shipment outcomes AFTER score construction. This is a
-- retrospective comparison, not evidence of future prediction performance.
SELECT r.RiskTier,
       COUNT(*) AS TotalOrders,
       SUM(b.IsShipped) AS ShippedOrders,
       SUM(b.IsLate) AS LateOrders,
       SUM(1 - b.IsShipped) AS UnshippedOrders,
       1.0 * SUM(b.IsLate) / NULLIF(SUM(b.IsShipped), 0) AS LateShipmentRate
FROM #RiskScores AS r
JOIN #OrderBase AS b ON b.OrderID = r.OrderID
GROUP BY r.RiskTier
ORDER BY r.RiskTier;

-- Recorded project totals: 830 total / 809 shipped / 37 late / 21 unshipped.
-- Reconcile locally. Do not assume these totals for a different data version.
DROP TABLE #RiskScores;
DROP TABLE #OrderBase;
