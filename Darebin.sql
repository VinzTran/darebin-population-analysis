/* Darebin population sample project
   Source: ABS Data by region, Estimated Resident Population 2020–2025
   Question: How is Darebin's population changing and ageing? */

-- Darebin population sample project
CREATE DATABASE DarebinSample
GO
USE DarebinSample

-- Count rows 
Select COUNT(*) as NorthRows 
FROM [dbNorth_Raw]

Select COUNT(*) as SouthRows 
FROM [dbSouth_Raw]

-- Data insection for ERP 
Select * 
FROM [dbNorth_Raw]
WHERE Measure_Code LIKE '%ERP%'


Select * 
FROM [dbSouth_Raw]
WHERE Measure_Code LIKE '%ERP%'

-- Create clean tables: ERP rows only, year columns as numbers
SELECT Measure_Code, Parent_Description, Description,
       TRY_CAST([_2020] AS float) AS [_2020],
       TRY_CAST([_2021] AS float) AS [_2021],
       TRY_CAST([_2022] AS float) AS [_2022],
       TRY_CAST([_2023] AS float) AS [_2023],
       TRY_CAST([_2024] AS float) AS [_2024],
       TRY_CAST([_2025] AS float) AS [_2025]
INTO DarebinNorth
FROM dbNorth_Raw
WHERE Measure_Code LIKE 'ERP[_]%'

SELECT Measure_Code, Parent_Description, Description,
       TRY_CAST([_2020] AS float) AS [_2020],
       TRY_CAST([_2021] AS float) AS [_2021],
       TRY_CAST([_2022] AS float) AS [_2022],
       TRY_CAST([_2023] AS float) AS [_2023],
       TRY_CAST([_2024] AS float) AS [_2024],
       TRY_CAST([_2025] AS float) AS [_2025]
INTO DarebinSouth
FROM dbSouth_Raw
WHERE Measure_Code LIKE 'ERP[_]%'

-- Check new table
Select * 
FROM DarebinNorth

Select * 
FROM DarebinSouth 

-- Combine North and South table
GO
CREATE VIEW vw_PopulationLong AS
SELECT 'Darebin - North' AS Region,
       Measure_Code AS MeasureCode,
       Description,
       CAST(REPLACE(YearCol, '_', '') AS smallint) AS [Year],
       [Value]
FROM DarebinNorth
UNPIVOT ([Value] FOR YearCol IN ([_2020],[_2021],[_2022],[_2023],[_2024],[_2025])) AS n

UNION ALL

SELECT 'Darebin - South',
       Measure_Code,
       Description,
       CAST(REPLACE(YearCol, '_', '') AS smallint),
       [Value]
FROM DarebinSouth
UNPIVOT ([Value] FOR YearCol IN ([_2020],[_2021],[_2022],[_2023],[_2024],[_2025])) AS s
GO

-- Check the combined view
SELECT * 
FROM vw_PopulationLong 
ORDER BY Region, MeasureCode, [Year]

SELECT Region, COUNT(*) AS RowsPerRegion 
FROM vw_PopulationLong 
GROUP BY Region

-- DATA QUALITY CHECKS
-- Duplicates
SELECT Measure_Code, COUNT(*) AS Times
FROM DarebinNorth
GROUP BY Measure_Code
HAVING COUNT(*) > 1

SELECT Measure_Code, COUNT(*) AS Times
FROM DarebinSouth
GROUP BY Measure_Code
HAVING COUNT(*) > 1

-- Nothing lost in conversion
SELECT Measure_Code, [_2025] AS RawValue
FROM dbNorth_Raw
WHERE Measure_Code LIKE 'ERP[_]%'
  AND [_2025] IS NOT NULL
  AND TRY_CAST([_2025] AS float) IS NULL

-- Totals add up: males + females = persons (expect Difference = 0)
SELECT Region, [Year],
       SUM(CASE WHEN MeasureCode = 'ERP_M_20' THEN [Value] END) AS Males,
       SUM(CASE WHEN MeasureCode = 'ERP_F_20' THEN [Value] END) AS Females,
       SUM(CASE WHEN MeasureCode = 'ERP_P_20' THEN [Value] END) AS Persons,
       SUM(CASE WHEN MeasureCode IN ('ERP_M_20','ERP_F_20') THEN [Value] END)
     - SUM(CASE WHEN MeasureCode = 'ERP_P_20' THEN [Value] END) AS Difference
FROM vw_PopulationLong
WHERE MeasureCode IN ('ERP_M_20','ERP_F_20','ERP_P_20')
GROUP BY Region, [Year]
ORDER BY Region, [Year]

-- Values make sense
SELECT *
FROM vw_PopulationLong
WHERE [Value] < 0
   OR (RIGHT(Description, 3) = '(%)' AND [Value] > 100)

-- ANALYSIS
-- Total population each year, with change and % growth on the year before
GO
CREATE VIEW vw_PopulationTrend AS
SELECT Region, [Year],
       [Value] AS Population,
       [Value] - LAG([Value]) OVER (PARTITION BY Region ORDER BY [Year]) AS ChangeFromLastYear,
       ROUND(100.0 * ([Value] - LAG([Value]) OVER (PARTITION BY Region ORDER BY [Year]))
             / LAG([Value]) OVER (PARTITION BY Region ORDER BY [Year]), 1) AS GrowthPct
FROM vw_PopulationLong
WHERE MeasureCode = 'ERP_P_20'
GO

SELECT * 
FROM vw_PopulationTrend 
ORDER BY Region, [Year]

-- Age structures 
GO
CREATE VIEW vw_AgeStructure AS
WITH AgeRows AS (
    SELECT Region, [Year],
           CASE WHEN Description LIKE 'Females - %' THEN 'Female' ELSE 'Male' END AS Sex,
           REPLACE(REPLACE(REPLACE(Description, 'Females - ', ''), 'Males - ', ''), ' (no.)', '') AS AgeGroup,
           [Value] AS Population
    FROM vw_PopulationLong
    WHERE (Description LIKE 'Males - %' OR Description LIKE 'Females - %')
      AND Description LIKE '%(no.)'
)
SELECT Region, [Year], Sex, AgeGroup,
       TRY_CAST(LEFT(AgeGroup, PATINDEX('%[^0-9]%', AgeGroup) - 1) AS int) AS AgeStart,
       Population
FROM AgeRows
GO

SELECT * 
FROM vw_AgeStructure
WHERE Region = 'Darebin - North' AND [Year] = 2025
ORDER BY Sex, AgeStart

-- Share of residents aged 65 and over
GO
CREATE VIEW vw_Ageing AS
SELECT Region, [Year],
       SUM(Population) AS TotalPopulation,
       SUM(CASE WHEN AgeStart >= 65 THEN Population ELSE 0 END) AS Aged65Plus,
       ROUND(100.0 * SUM(CASE WHEN AgeStart >= 65 THEN Population ELSE 0 END)
             / SUM(Population), 1) AS PctAged65Plus
FROM vw_AgeStructure
GROUP BY Region, [Year]
GO

SELECT * 
FROM vw_Ageing 
ORDER BY Region, [Year]

-- Which age group grew most 
SELECT Region, AgeGroup,
       SUM(CASE WHEN [Year] = 2025 THEN Population END)
     - SUM(CASE WHEN [Year] = 2020 THEN Population END) AS Change_2020to2025
FROM vw_AgeStructure
GROUP BY Region, AgeGroup
ORDER BY Change_2020to2025 DESC


Select * 
FROM vw_PopulationLong