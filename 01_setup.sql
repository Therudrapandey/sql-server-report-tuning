-- Creates a demo database with 50,000 customers and 2,000,000 generated orders.
-- All data is synthetic and the same on every run.
IF DB_ID(N'ReportTuningDemo') IS NULL CREATE DATABASE ReportTuningDemo;
GO
ALTER DATABASE ReportTuningDemo SET RECOVERY SIMPLE;
GO
USE ReportTuningDemo;
GO
DROP PROCEDURE IF EXISTS dbo.RunBenchmark, dbo.OrderReport_Before, dbo.OrderReport_After;
DROP TABLE IF EXISTS dbo.BenchmarkRuns, dbo.Orders, dbo.Customers;
GO
CREATE TABLE dbo.Customers
(
    CustomerId int          NOT NULL CONSTRAINT PK_Customers PRIMARY KEY,
    FullName   varchar(100) NOT NULL,
    Region     varchar(20)  NOT NULL
);
CREATE TABLE dbo.Orders
(
    OrderId    int           NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerId int           NOT NULL CONSTRAINT FK_Orders_Customers REFERENCES dbo.Customers (CustomerId),
    OrderDate  datetime2(0)  NOT NULL,
    Status     varchar(20)   NOT NULL,
    Amount     decimal(10,2) NOT NULL,
    Notes      varchar(200)  NOT NULL
);
CREATE TABLE dbo.BenchmarkRuns
(
    RunId     int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ProcName  sysname     NOT NULL,
    Scenario  varchar(60) NOT NULL,
    ElapsedMs int         NOT NULL
);
GO
WITH n AS
(
    SELECT TOP (50000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_columns AS a CROSS JOIN sys.all_columns AS b
)
INSERT dbo.Customers (CustomerId, FullName, Region)
SELECT n, CONCAT('Customer ', n),
       CASE n % 4 WHEN 0 THEN 'North' WHEN 1 THEN 'South' WHEN 2 THEN 'East' ELSE 'West' END
FROM n;
GO
WITH n AS
(
    SELECT TOP (2000000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_columns AS a CROSS JOIN sys.all_columns AS b
)
INSERT dbo.Orders WITH (TABLOCK) (OrderId, CustomerId, OrderDate, Status, Amount, Notes)
SELECT n,
       (n * 104729) % 50000 + 1,
       DATEADD(SECOND, CAST((n * 7919) % 63072000 AS int), '2024-01-01'),   -- spread over about two years
       CASE n % 10 WHEN 0 THEN 'Cancelled' WHEN 1 THEN 'Pending' ELSE 'Completed' END,
       CAST((n * 31) % 100000 / 100.0 + 1 AS decimal(10,2)),
       REPLICATE('x', 150)
FROM n;
GO
UPDATE STATISTICS dbo.Orders WITH FULLSCAN;
SELECT COUNT(*) AS Orders, MIN(OrderDate) AS FirstOrder, MAX(OrderDate) AS LastOrder FROM dbo.Orders;
GO
