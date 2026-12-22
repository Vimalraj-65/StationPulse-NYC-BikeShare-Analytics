# Automated Data Collection

## Original Collector Repository

[StationPulse Data Collector](https://github.com/Vimalraj-65/StationPulse)

## Data Source

NYC Citi Bike – General Bikeshare Feed Specification (GBFS)

API Endpoint:
https://gbfs.citibikenyc.com/gbfs/en/station_status.json

## Source Code

- [Python Collector](https://github.com/Vimalraj-65/StationPulse/blob/main/collector.py)
- [GitHub Actions Workflow](https://github.com/Vimalraj-65/StationPulse/blob/main/.github/workflows/collect.yml)

## Collection Process

1. Request station availability data from the GBFS API.
2. Extract station information from the JSON response.
3. Record the collection timestamp in UTC.
4. Save station observations in CSV format.
5. Schedule collection using GitHub Actions.
6. Store collected CSV files as workflow artifacts.

## Collection Frequency

The workflow was configured to run every five minutes.
Actual execution intervals varied, resulting in
collection gaps.

## Technologies Used

- Python
- Requests
- CSV
- REST API
- GitHub Actions

## Purpose

This collection pipeline provides the historical station
availability observations used for data preparation
and downstream analytics.

The original collector is maintained in a separate
repository to preserve its development history.
