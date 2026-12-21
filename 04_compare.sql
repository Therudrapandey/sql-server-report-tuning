USE ReportTuningDemo;
GO
-- 1. Timings: average of five warm runs.
SELECT Scenario,
       AVG(CASE WHEN ProcName = N'dbo.OrderReport_Before' THEN 1.0 * ElapsedMs END) AS BeforeMs,
       AVG(CASE WHEN ProcName = N'dbo.OrderReport_After'  THEN 1.0 * ElapsedMs END) AS AfterMs
FROM dbo.BenchmarkRuns
GROUP BY Scenario
ORDER BY Scenario;
GO
-- 2. Correctness: both versions must return the same rows. Expect 0 differences.
CREATE TABLE #b (OrderId int, OrderDate datetime2(0), Status varchar(20), Amount decimal(10,2),
                 Notes varchar(200), FullName varchar(100), Region varchar(20), TotalRows int);
SELECT * INTO #a FROM #b;
INSERT #b EXEC dbo.OrderReport_Before '2025-01-01', '2025-03-31', NULL, 2000, 50;
INSERT #a EXEC dbo.OrderReport_After  '2025-01-01', '2025-03-31', NULL, 2000, 50;
INSERT #b EXEC dbo.OrderReport_Before '2025-01-01', '2025-03-31', 'Pending', 1, 50;
INSERT #a EXEC dbo.OrderReport_After  '2025-01-01', '2025-03-31', 'Pending', 1, 50;
SELECT (SELECT COUNT(*) FROM #b) AS BeforeRows, (SELECT COUNT(*) FROM #a) AS AfterRows,
       (SELECT COUNT(*) FROM (SELECT * FROM #b EXCEPT SELECT * FROM #a) AS x)
     + (SELECT COUNT(*) FROM (SELECT * FROM #a EXCEPT SELECT * FROM #b) AS y) AS Differences;
GO
