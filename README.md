# darebin-population-analysis
SQL Server + Power BI analysis of Darebin's population (ABS ERP, 2020–2025)
# Darebin Population Analysis

**Question:** Who will Darebin need to serve, and where?

## Data
ABS Data by region, Estimated Resident Population (30 June), Darebin North and Darebin South, 2020–2025.

## What I built
1. **Raw layer:** loaded both CSVs into SQL Server untouched
2. **Clean layer:** filtered to population measures, converted types safely (TRY_CAST)
3. **Curated layer:** reshaped wide to long (UNPIVOT), combined regions (UNION ALL), built views for trend (LAG), age structure and ageing
4. **Quality checks:** duplicates, conversion loss, totals reconciliation, validity — all passed
5. **Power BI:** star schema (Region and Year dimensions), DAX measures, one-page dashboard

## Key findings
- Population of 162,496 in 2025, up 3.5% since 2020
- ~4% dip in 2021 (likely pandemic-related); North recovered faster (+4.8% vs +1.0%)
- Adults aged 25–39 are the largest group; about 1 in 7 residents is 65+

## Limitations
Two large areas only (not suburbs); ERP is an estimate; the period includes COVID; shows what changed, not why.

## Dashboard
![Dashboard](Darebin-Dashboard-2020-2025pbix.pdf)
