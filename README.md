# StationPulse | NYC Bike Share Analytics

An end-to-end data analytics project focused on bike
availability, dock shortages and station-level operational
risk across the NYC Citi Bike network.

[View Interactive Tableau Dashboard](https://public.tableau.com/views/StationPulse-NYCBikeShareAnalytics/ExecutiveOverview_1)

## Business Problem

Bike-sharing customers may experience two major problems:

- No available bikes to start a journey.
- No available docks to return a bike.

StationPulse investigates these availability problems,
identifies high-risk stations and provides recommendations
to support bike rebalancing and operational planning.

## Project Objectives

- Collect station availability data through an API.
- Analyze bike and dock shortage patterns.
- Evaluate data collection reliability.
- Identify high-risk stations using statistical methods.
- Develop interactive dashboards for operational insights.

## Technology Stack

| Tool | Purpose |
|---|---|
| REST API / GBFS | Data collection |
| GitHub Actions | Scheduled data collection |
| Python | Data processing |
| Pandas | Cleaning and feature engineering |
| Google Colab | Exploratory data analysis |
| PostgreSQL | Business analysis and validation |
| pgAdmin | Database management |
| Tableau Public | Interactive data visualization |
| GitHub | Project documentation |

## Project Workflow

API Data Collection
→ Data Cleaning
→ Feature Engineering
→ Exploratory Data Analysis
→ PostgreSQL Analysis
→ Station Metadata Integration
→ Statistical Risk Classification
→ Tableau Dashboards
→ Business Recommendations

## Dataset Overview

| Metric | Value |
|---|---:|
| Cleaned records | 694,403 |
| Operational observations | 675,099 |
| Historical stations | 2,477 |
| Collection snapshots | 276 |
| Metadata matching rate | 99.76% |

Analysis period: October 11–26, 2026.

## Key Business Findings

| KPI | Result |
|---|---:|
| Bike shortage rate | 5.07% |
| Dock shortage rate | 9.70% |
| Simultaneous shortage rate | 0.15% |
| Eligible geographical stations | 2,437 |
| High-risk stations | 400 |
| High-risk station percentage | 16.41% |

Dock shortages occurred approximately 1.91 times
as frequently as bike shortages within the analyzed
observations.

## Statistical and SQL Techniques

- Aggregate functions and conditional aggregation
- Common Table Expressions (CTEs)
- Window functions
- SQL joins and views
- Time-based analysis
- Interquartile Range (IQR)
- Pearson correlation
- Station risk classification
- Data quality validation

## Tableau Dashboards

### 1. Executive Overview
Overall station availability and business KPIs.

### 2. Temporal Analysis
Hourly, daily and weekday/weekend shortage patterns.

### 3. Geographical Risk Analysis
Station locations and statistical risk categories.

### 4. Operational Insights
High-risk stations and rebalancing priorities.

[Explore Dashboard Images](dashboards/)

## Repository Structure

| Folder | Description |
|---|---|
| data/ | Dataset documentation |
| notebooks/ | Python analysis notebook |
| sql/ | Consolidated PostgreSQL analysis |
| dashboards/ | Tableau dashboard images and links |
| reports/ | Business findings and recommendations |

## Business Recommendations

- Prioritize stations with frequent dock shortages.
- Redistribute bikes between high-risk stations.
- Investigate stations experiencing both risk types.
- Use temporal patterns to support rebalancing schedules.
- Improve collection reliability and monitoring.

[Read the Business Insights Report](reports/Business_Insights.md)

## Project Limitations

- Irregular data collection intervals.
- Limited historical observation period.
- Uneven hourly and daily coverage.
- Availability records do not represent actual trip counts.
- Station metadata was collected after the analysis period.
- Synthetic supplemental data was excluded from the
  final analytical dataset. All 694,403 cleaned
  records were verified against the original data.

## Future Scope

- Continuous automated data collection.
- Integration of weather and trip history.
- Predictive shortage forecasting.
- Optimization of bike redistribution strategies.

## Project Development

Developed as a data analytics portfolio project.
Generative AI was used for learning support, code
assistance, debugging and documentation.

## Reproducing the Analysis

- The original API collector and automation workflow
  are documented in the [collection folder](collection/).
- The Python notebook uses CSV inputs stored in Google Drive.
- The SQL script requires the prepared station-status
  and station-metadata CSV files.
- Full historical datasets are not included in this repository.

## Conclusion

StationPulse demonstrates an end-to-end analytics
workflow connecting API data collection, Python,
PostgreSQL and Tableau to support business-oriented
operational decision-making.
