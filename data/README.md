# StationPulse - Dataset Documentation

## Data Source

The project uses NYC Citi Bike station availability
data through the General Bikeshare Feed Specification
(GBFS) API.

## Dataset Overview

| Metric | Value |
|---|---:|
| Cleaned records | 694,403 |
| Operational records | 675,099 |
| Excluded records | 19,304 |
| Historical stations | 2,477 |
| Collection snapshots | 276 |
| Metadata stations | 2,520 |
| Matched stations | 2,471 |
| Metadata matching rate | 99.76% |

## Data Dictionary

| Column | Description |
|---|---|
| collection_time | Observation timestamp |
| station_id | Unique station identifier |
| num_bikes_available | Available bikes |
| num_docks_available | Available docking spaces |
| is_installed | Station installation status |
| is_renting | Bike rental status |
| is_returning | Bike return status |
| is_bike_shortage | Zero bikes available |
| is_dock_shortage | Zero docks available |
| is_both_shortage | Both shortages simultaneously |

## Data Preparation

- Missing value and duplicate checks
- Operational station filtering
- Timestamp conversion
- Shortage feature engineering
- Station metadata integration
- Data quality validation

## Dataset Limitations

- Irregular collection intervals
- Limited observation period
- Uneven hourly and daily coverage
- Historical and metadata collection dates differ
- Availability observations are not actual trip counts

## Dataset Provenance Verification

- Original collected records: 696,507
- Cleaned records: 694,403
- Cleaned records matching original data: 694,403
- Synthetic records included: 0

The final cleaned dataset excludes the separately
prepared synthetic supplement.

## Tools Used

- Python
- Pandas
- Google Colab
- PostgreSQL
- GitHub Actions
