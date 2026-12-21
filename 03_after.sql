USE ReportTuningDemo;
GO
-- Two narrow indexes: one for the date range, one for status + date.
DROP INDEX IF EXISTS IX_Orders_OrderDate ON dbo.Orders;
DROP INDEX IF EXISTS IX_Orders_Status_OrderDate ON dbo.Orders;
CREATE INDEX IX_Orders_OrderDate        ON dbo.Orders (OrderDate DESC, OrderId DESC) INCLUDE (Status);
CREATE INDEX IX_Orders_Status_OrderDate ON dbo.Orders (Status, OrderDate DESC, OrderId DESC);
GO
CREATE OR ALTER PROCEDURE dbo.OrderReport_After
    @From date, @To date, @Status varchar(20) = NULL, @Page int = 1, @PageSize int = 50
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Start datetime2(0) = @From, @End datetime2(0) = DATEADD(DAY, 1, @To), @Total int;

    -- Count on a narrow index. RECOMPILE gives each filter combination its own plan.
    SELECT @Total = COUNT(*)
    FROM dbo.Orders AS o
    WHERE o.OrderDate >= @Start AND o.OrderDate < @End
      AND (@Status IS NULL OR o.Status = @Status)
    OPTION (RECOMPILE);

    -- Phase 1: find only the keys for this page.
    CREATE TABLE #page (OrderId int NOT NULL PRIMARY KEY);
    INSERT #page (OrderId)
    SELECT o.OrderId
    FROM dbo.Orders AS o
    WHERE o.OrderDate >= @Start AND o.OrderDate < @End
      AND (@Status IS NULL OR o.Status = @Status)
    ORDER BY o.OrderDate DESC, o.OrderId DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY
    OPTION (RECOMPILE);

    -- Phase 2: read the wide columns for those rows only.
    SELECT o.OrderId, o.OrderDate, o.Status, o.Amount, o.Notes, c.FullName, c.Region, @Total AS TotalRows
    FROM #page AS p
    JOIN dbo.Orders AS o ON o.OrderId = p.OrderId
    JOIN dbo.Customers AS c ON c.CustomerId = o.CustomerId
    ORDER BY o.OrderDate DESC, o.OrderId DESC;
END
GO
EXEC dbo.RunBenchmark @ProcName = N'dbo.OrderReport_After';
GO
