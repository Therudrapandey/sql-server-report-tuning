USE ReportTuningDemo;
GO
-- A paged order report written the way it often appears in older systems.
CREATE OR ALTER PROCEDURE dbo.OrderReport_Before
    @From date, @To date, @Status varchar(20) = NULL, @Page int = 1, @PageSize int = 50
AS
BEGIN
    SET NOCOUNT ON;
    SELECT o.OrderId, o.OrderDate, o.Status, o.Amount, o.Notes, c.FullName, c.Region,
           COUNT(*) OVER () AS TotalRows                                -- carries every wide row
    FROM dbo.Orders AS o
    JOIN dbo.Customers AS c ON c.CustomerId = o.CustomerId
    WHERE CONVERT(varchar(10), o.OrderDate, 120)                        -- function on the column: no index seek
          BETWEEN CONVERT(varchar(10), @From, 120) AND CONVERT(varchar(10), @To, 120)
      AND o.Status = ISNULL(@Status, o.Status)                          -- one plan for two different questions
    ORDER BY o.OrderDate DESC, o.OrderId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO
-- Runs a report procedure once to warm the cache, then five timed runs per scenario.
CREATE OR ALTER PROCEDURE dbo.RunBenchmark @ProcName sysname
AS
BEGIN
    SET NOCOUNT ON;
    DELETE dbo.BenchmarkRuns WHERE ProcName = @ProcName;
    CREATE TABLE #sink (OrderId int, OrderDate datetime2(0), Status varchar(20), Amount decimal(10,2),
                        Notes varchar(200), FullName varchar(100), Region varchar(20), TotalRows int);
    DECLARE @s int = 1, @i int, @status varchar(20), @page int, @name varchar(60), @t datetime2(7), @ms int;
    WHILE @s <= 3
    BEGIN
        SELECT @status = CASE @s WHEN 3 THEN 'Pending' END,
               @page   = CASE @s WHEN 2 THEN 2000 ELSE 1 END,
               @name   = CASE @s WHEN 1 THEN 'All statuses, page 1'
                                 WHEN 2 THEN 'All statuses, page 2000'
                                 ELSE 'Pending only, page 1' END,
               @i = 0;
        WHILE @i <= 5
        BEGIN
            TRUNCATE TABLE #sink;
            SET @t = SYSUTCDATETIME();
            INSERT #sink EXEC @ProcName @From = '2025-01-01', @To = '2025-03-31',
                                        @Status = @status, @Page = @page, @PageSize = 50;
            SET @ms = DATEDIFF(MILLISECOND, @t, SYSUTCDATETIME());
            IF @i > 0
                INSERT dbo.BenchmarkRuns (ProcName, Scenario, ElapsedMs) VALUES (@ProcName, @name, @ms);
            SET @i += 1;
        END
        SET @s += 1;
    END
END
GO
EXEC dbo.RunBenchmark @ProcName = N'dbo.OrderReport_Before';   -- run before any new index exists
GO
