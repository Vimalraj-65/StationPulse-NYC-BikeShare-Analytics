# StationPulse – Business Insights and Recommendations

## 1. Executive Summary

StationPulse analyzes bike and dock availability across
NYC Citi Bike stations to identify operational risks
and support station rebalancing decisions.

## 2. Key Performance Indicators

| Metric | Result |
|---|---:|
| Operational observations | 675,099 |
| Historical stations | 2,477 |
| Collection snapshots | 276 |
| Bike shortage rate | 5.07% |
| Dock shortage rate | 9.70% |
| Simultaneous shortage rate | 0.15% |
| Eligible geographical stations | 2,437 |
| High-risk stations | 400 |
| High-risk station percentage | 16.41% |

## 3. Key Findings

### Dock Availability

Dock shortages occurred approximately 1.91 times
as frequently as bike shortages in the analyzed
observations.

### Geographical Risk

| Risk Category | Stations |
|---|---:|
| Bike Risk Only | 260 |
| Dock Risk Only | 138 |
| Both Risks | 2 |
| Neither High Risk | 2,037 |

Risk categories were determined using IQR-based
statistical thresholds.

### Station Capacity

Station capacity showed a weak negative linear
correlation with shortage rates.

Capacity alone is therefore insufficient to explain
station availability problems.

### Data Collection Reliability

Irregular collection intervals resulted in uneven
temporal coverage. The observed shortage rates
should not be interpreted as continuous downtime.

## 4. Business Recommendations

- Redistribute bikes from full stations to stations
  experiencing frequent bike shortages.
- Prioritize stations with unusually high shortage rates.
- Investigate stations experiencing both risk types.
- Use hourly shortage patterns to plan rebalancing.
- Monitor station availability through regular API collection.
- Collect additional data before making permanent
  station capacity changes.

## 5. Future Improvements

- Improve data collection reliability.
- Extend the observation period.
- Integrate trip history and weather data.
- Develop predictive shortage models.
- Evaluate the effectiveness of rebalancing strategies.

## 6. Conclusion

StationPulse demonstrates how Python, PostgreSQL and
Tableau can transform station availability data into
actionable operational insights.
