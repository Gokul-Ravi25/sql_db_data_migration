
-- 10. Export your new schema with all its objects to a SQL script.

-- CHEMA EURO

IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'EURO')
BEGIN
    EXEC('CREATE SCHEMA EURO;');
END;

SELECT * FROM sys.schemas WHERE name = 'EURO'




-- VIEW [EURO].[v_ProductMultiColorUnder700]

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   VIEW [EURO].[v_ProductMultiColorUnder700] AS
        SELECT ProductID, Name, ListPrice, Color, Size
        FROM SalesLT.Product
        WHERE ListPrice < 700
          AND Color = 'Multi'
          AND Size IS NOT NULL;
GO


-- VIEW [EURO].[v_MountainBikesByPriceDesc]

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   VIEW [EURO].[v_MountainBikesByPriceDesc] AS
        SELECT TOP (100) PERCENT 
               p.ProductID, 
               p.Name, 
               p.ListPrice, 
               p.Color, 
               p.Size
        FROM SalesLT.Product p
        JOIN SalesLT.ProductCategory pc 
            ON p.ProductCategoryID = pc.ProductCategoryID
        WHERE pc.Name = 'Mountain Bikes'
        ORDER BY p.ListPrice DESC;
GO


-- VIEW [EURO].[v_MountainBikesNeverSoldByPriceAsc]

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   VIEW [EURO].[v_MountainBikesNeverSoldByPriceAsc] AS
        WITH MB AS (
            SELECT p.ProductID, p.Name, p.ListPrice, p.Color, p.Size
            FROM SalesLT.Product p
            JOIN SalesLT.ProductCategory pc 
                ON p.ProductCategoryID = pc.ProductCategoryID
            WHERE pc.Name = 'Mountain Bikes'
        )
        SELECT TOP (100) PERCENT 
               MB.ProductID, MB.Name, MB.ListPrice, MB.Color, MB.Size
        FROM MB
        LEFT JOIN SalesLT.SalesOrderDetail sod 
            ON MB.ProductID = sod.ProductID
        WHERE sod.ProductID IS NULL
        ORDER BY MB.ListPrice ASC;
GO


-- VIEW [EURO].[v_BikeCategoryPriceSummary]

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   VIEW [EURO].[v_BikeCategoryPriceSummary]
AS
WITH CategoryStats AS (
    SELECT 
        pc.Name AS CategoryName,
        MIN(p.ListPrice) AS MinPrice,
        MAX(p.ListPrice) AS MaxPrice,
        AVG(p.ListPrice) AS AvgPrice
    FROM SalesLT.Product p
    JOIN SalesLT.ProductCategory pc
        ON p.ProductCategoryID = pc.ProductCategoryID
    WHERE pc.Name IN ('Road Bikes', 'Touring Bikes', 'Mountain Bikes')
    GROUP BY pc.Name
)
SELECT 
    Dimension,
    [Road Bikes],
    [Touring Bikes],
    [Mountain Bikes]
FROM (
    SELECT 
        CategoryName,
        'Average price' AS Dimension,
        AvgPrice AS Value
    FROM CategoryStats
    UNION ALL
    SELECT 
        CategoryName,
        'Minimum price',
        MinPrice
    FROM CategoryStats
    UNION ALL
    SELECT 
        CategoryName,
        'Maximum price',
        MaxPrice
    FROM CategoryStats
) src
PIVOT (
    MAX(Value)
    FOR CategoryName IN ([Road Bikes], [Touring Bikes], [Mountain Bikes])
) p;
GO


-- PROCEDURE [EURO].[usp_GetCategoryColors]

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   PROCEDURE [EURO].[usp_GetCategoryColors]
    @ProductCategoryName NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @colors NVARCHAR(MAX);

    SELECT @colors =
        STRING_AGG(p.Color, ',') WITHIN GROUP (ORDER BY p.Color)
    FROM SalesLT.Product p
    JOIN SalesLT.ProductCategory pc
        ON p.ProductCategoryID = pc.ProductCategoryID
    WHERE pc.Name = @ProductCategoryName
      AND p.Color IS NOT NULL;

    IF @colors IS NULL
        SELECT 'No color selections for this category' AS AvailableColors;
    ELSE
        SELECT @colors AS AvailableColors;
END;
GO


-- FUNCTION [EURO].[ufn_MostPopularProductStats]

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   FUNCTION [EURO].[ufn_MostPopularProductStats]
(
    @ProductCategoryName NVARCHAR(100)
)
RETURNS TABLE
AS
RETURN
(
    WITH CategoryProducts AS (
        SELECT
            p.ProductID,
            p.Name AS ProductName,
            p.ListPrice AS ProductPrice
        FROM SalesLT.Product p
        JOIN SalesLT.ProductCategory pc
            ON p.ProductCategoryID = pc.ProductCategoryID
        WHERE pc.Name = @ProductCategoryName
    ),

    ProductSales AS (
        SELECT
            cp.ProductID,
            cp.ProductName,
            cp.ProductPrice,
            SUM(ISNULL(sod.OrderQty,0)) AS TotalQtySold
        FROM CategoryProducts cp
        LEFT JOIN SalesLT.SalesOrderDetail sod
            ON cp.ProductID = sod.ProductID
        GROUP BY cp.ProductID, cp.ProductName, cp.ProductPrice
    ),

    CategoryPriceStats AS (
        SELECT
            MIN(ProductPrice) AS MinimumCategoryPrice,
            MAX(ProductPrice) AS MaximumCategoryPrice,
            AVG(ProductPrice) AS AverageCategoryPrice
        FROM CategoryProducts
    ),

    MostPopular AS (
        SELECT TOP 1
            ps.ProductID,
            ps.ProductName,
            ps.ProductPrice,
            ps.TotalQtySold
        FROM ProductSales ps
        ORDER BY ps.TotalQtySold DESC, ps.ProductName
    )

    SELECT 
        mp.ProductName,
        vpad.Description AS ProductDescription,
        mp.ProductPrice,
        cps.MinimumCategoryPrice,
        cps.MaximumCategoryPrice,
        cps.AverageCategoryPrice
    FROM MostPopular mp
    LEFT JOIN SalesLT.vProductAndDescription vpad
        ON mp.ProductID = vpad.ProductID
    CROSS JOIN CategoryPriceStats cps
);
GO
