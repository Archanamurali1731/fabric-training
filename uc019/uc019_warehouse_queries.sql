-- UC019 Warehouse sample: T-SQL analysis of taxi trips
-- Warehouse: WH_Sample (WS-Learn-Dev)

-- R1: Explore tables
SELECT 'Trip' AS table_name, COUNT(*) AS row_count FROM dbo.Trip
UNION ALL SELECT 'Medallion', COUNT(*) FROM dbo.Medallion
UNION ALL SELECT 'Date', COUNT(*) FROM dbo.[Date]
UNION ALL SELECT 'Time', COUNT(*) FROM dbo.[Time];

-- R2a: Trips per medallion
SELECT m.MedallionCode, COUNT(*) AS trips
FROM dbo.Trip AS t
JOIN dbo.Medallion AS m ON t.MedallionID = m.MedallionID
GROUP BY m.MedallionCode
ORDER BY trips DESC;

-- R2b: Trips by passenger count
SELECT PassengerCount, COUNT(*) AS trips
FROM dbo.Trip
GROUP BY PassengerCount
ORDER BY PassengerCount;

-- R2c: Weekday hourly distribution excluding holidays
SELECT tm.HourNumber AS pickup_hour, COUNT(*) AS trips
FROM dbo.Trip AS t
JOIN dbo.[Date] AS d ON t.DateID = d.DateID
JOIN dbo.[Time] AS tm ON t.PickupTimeID = tm.TimeID
WHERE d.IsWeekday = 1 AND d.IsHolidayUSA = 0
GROUP BY tm.HourNumber
ORDER BY pickup_hour;

-- R3: Monthly medallion ranking (window function)
WITH monthly AS (
    SELECT d.[Year], d.[Month], d.MonthName, m.MedallionCode, COUNT(*) AS trips
    FROM dbo.Trip AS t
    JOIN dbo.[Date] AS d ON t.DateID = d.DateID
    JOIN dbo.Medallion AS m ON t.MedallionID = m.MedallionID
    GROUP BY d.[Year], d.[Month], d.MonthName, m.MedallionCode
)
SELECT [Year], MonthName, MedallionCode, trips,
       RANK() OVER (PARTITION BY [Year], [Month] ORDER BY trips DESC) AS rank_in_month
FROM monthly
ORDER BY [Year], [Month], rank_in_month;

-- R4: View for Power BI
CREATE VIEW dbo.vw_hourly_demand
AS
SELECT tm.HourNumber AS pickup_hour,
       COUNT(*) AS trips,
       CAST(AVG(t.FareAmount) AS DECIMAL(10,2)) AS avg_fare
FROM dbo.Trip AS t
JOIN dbo.[Date] AS d ON t.DateID = d.DateID
JOIN dbo.[Time] AS tm ON t.PickupTimeID = tm.TimeID
WHERE d.IsWeekday = 1 AND d.IsHolidayUSA = 0
GROUP BY tm.HourNumber;
