-- =====================================================================
-- STATIONPULSE | NYC BIKE-SHARE AVAILABILITY AND SHORTAGE ANALYTICS
-- PostgreSQL | Database: stationpulse | Portfolio SQL script
-- =====================================================================
-- HOW TO USE
-- 1. Connect to the stationpulse database (create it separately if needed).
-- 2. On a fresh database, execute SECTION A only to create the two tables.
-- 3. Import the original feature-engineered operational station-status CSV
--    (11 columns in the order shown below) into public.station_status.
--    Import station_metadata.csv (8 columns) into public.station_metadata.
--    In pgAdmin Import/Export Data: format CSV, Header Yes.
--    Do not repeat imports into populated tables. No data is deleted here.
-- 4. Execute SECTION B to check inputs, then C through H in order.
--    If using your existing populated StationPulse database, skip A/imports.
--    Run selected sections individually to see each result in pgAdmin.
-- 5. Optional section I provides the final metrics in a single result table.
--
-- DATA CONTRACT
-- station_status contains operational observations only: installed, renting
-- and returning all equal 1. Shortage flags are 0/1; both means zero bikes
-- AND zero docks in the same observation. No customer trip counts are used.
-- Historical project reference: 675099 operational rows, 2477 stations,
-- 276 distinct collection timestamps; metadata: 2520 rows, 2471 matches.
-- These are reference results, not requirements for future datasets.
-- Five-minute coverage is estimated; snapshot gaps mean observed rates
-- are not continuous time-weighted estimates. Time analyses use NYC time.
-- Metadata was collected later than historical status data.
--
-- Original sources: Final.zip (35 SQL files). The identical geographical
-- query is included once. The two final report formats are retained.
-- The metadata table DDL and input checks below were added for reproducibility.
-- Step 20.03 was not present in the archive; no original query was invented.
-- =====================================================================

-- ===================== SECTION A: DATABASE SETUP ======================
SET search_path TO public;


CREATE TABLE IF NOT EXISTS public.station_status (
    collection_time TIMESTAMPTZ,
    station_id TEXT,
    num_bikes_available NUMERIC,
    num_docks_available NUMERIC,
    is_installed NUMERIC,
    is_renting NUMERIC,
    is_returning NUMERIC,
    date DATE,
    is_bike_shortage INTEGER,
    is_dock_shortage INTEGER,
    is_both_shortage INTEGER
);

-- Metadata table: station IDs are text (UUIDs and numeric-looking IDs).
CREATE TABLE IF NOT EXISTS public.station_metadata (
    station_id TEXT PRIMARY KEY,
    station_name TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    capacity INTEGER,
    region_id TEXT,
    station_type TEXT,
    metadata_collection_date DATE
);

-- PAUSE HERE on a new database. Import the two CSV files before continuing.

-- ===================== SECTION B: INPUT VERIFICATION ==================
SET search_path TO public;

-- Added checks: inspect these results before running further sections.
-- Expected: both tables nonempty; all invalid/duplicate counts zero.
SELECT
    COUNT(*) AS status_rows,
    COUNT(*) FILTER (
        WHERE is_installed IS DISTINCT FROM 1
           OR is_renting IS DISTINCT FROM 1
           OR is_returning IS DISTINCT FROM 1
    ) AS nonoperational_rows,
    COUNT(*) FILTER (
        WHERE station_id IS NULL OR collection_time IS NULL
           OR num_bikes_available IS NULL OR num_bikes_available < 0
           OR num_docks_available IS NULL OR num_docks_available < 0
           OR is_bike_shortage IS DISTINCT FROM
                (num_bikes_available = 0)::INTEGER
           OR is_dock_shortage IS DISTINCT FROM
                (num_docks_available = 0)::INTEGER
           OR is_both_shortage IS DISTINCT FROM
                (num_bikes_available = 0 AND num_docks_available = 0)::INTEGER
    ) AS invalid_status_rows,
    COUNT(*) - COUNT(DISTINCT (station_id, collection_time))
        AS duplicate_station_snapshot_rows
FROM public.station_status;

SELECT COUNT(*) AS metadata_rows,
       COUNT(*) - COUNT(DISTINCT station_id) AS duplicate_or_missing_id_rows
FROM public.station_metadata;


-- ---------------------------------------------------------------------
-- Source: 02_data_verification.sql
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS total_observations
FROM station_status;

SELECT *
FROM station_status
LIMIT 5;


-- ===================== SECTION C: BUSINESS KPIs AND TOP STATIONS =====================


-- ---------------------------------------------------------------------
-- Source: 03_business_analysis.sql
-- ---------------------------------------------------------------------
SELECT
    COUNT(*) AS total_observations,
    COUNT(DISTINCT station_id) AS total_stations,
    SUM(is_bike_shortage) AS bike_shortage_observations,
    SUM(is_dock_shortage) AS dock_shortage_observations,
    SUM(is_both_shortage) AS both_shortage_observations,
    ROUND(AVG(is_bike_shortage) * 100, 2) AS bike_shortage_rate,
    ROUND(AVG(is_dock_shortage) * 100, 2) AS dock_shortage_rate,
    ROUND(AVG(is_both_shortage) * 100, 2) AS both_shortage_rate
FROM station_status;


-- ---------------------------------------------------------------------
-- Source: 04_top_10_bike_shortage_stations.sql
-- ---------------------------------------------------------------------
-- Top 10 stations by bike shortage rate

SELECT
    station_id,
    COUNT(*) AS total_observations,
    SUM(is_bike_shortage) AS bike_shortage_observations,
    ROUND(AVG(is_bike_shortage) * 100, 2)
        AS bike_shortage_rate
FROM station_status
GROUP BY station_id
HAVING COUNT(*) >= 200
ORDER BY bike_shortage_rate DESC, station_id
LIMIT 10;


-- ---------------------------------------------------------------------
-- Source: 05_top_10_dock_shortage_stations.sql
-- ---------------------------------------------------------------------
-- Top 10 stations by dock shortage rate

SELECT
    station_id,
    COUNT(*) AS total_observations,
    SUM(is_dock_shortage) AS dock_shortage_observations,
    ROUND(AVG(is_dock_shortage) * 100, 2)
        AS dock_shortage_rate
FROM station_status
GROUP BY station_id
HAVING COUNT(*) >= 200
ORDER BY dock_shortage_rate DESC, station_id
LIMIT 10;


-- ---------------------------------------------------------------------
-- Source: 06_simultaneous_shortage_analysis.sql
-- ---------------------------------------------------------------------
-- Top 10 stations by simultaneous shortage rate

SELECT
    station_id,
    COUNT(*) AS total_observations,
    SUM(is_both_shortage) AS both_shortage_observations,
    ROUND(AVG(is_both_shortage) * 100, 2)
        AS both_shortage_rate
FROM station_status
GROUP BY station_id
HAVING COUNT(*) >= 200
   AND SUM(is_both_shortage) > 0
ORDER BY both_shortage_rate DESC, station_id
LIMIT 10;


-- ===================== SECTION D: COLLECTION RELIABILITY AND TIME PATTERNS =====================


-- ---------------------------------------------------------------------
-- Source: 07_data_collection_reliability.sql
-- ---------------------------------------------------------------------
-- Data collection coverage

SELECT
    MIN(collection_time) AS first_collection,
    MAX(collection_time) AS last_collection,
    MAX(collection_time) - MIN(collection_time)
        AS collection_period,
    COUNT(DISTINCT collection_time)
        AS total_collection_snapshots,
    COUNT(*) AS total_observations
FROM station_status;


-- ---------------------------------------------------------------------
-- Source: 08_collection_reliability_kpis.sq.sql
-- ---------------------------------------------------------------------
-- Step 2: Expected vs actual collection coverage

WITH collection_summary AS (
    SELECT
        COUNT(DISTINCT collection_time)
            AS actual_snapshots,
        FLOOR(
            EXTRACT(EPOCH FROM
                (MAX(collection_time) - MIN(collection_time))
            ) / 300
        ) + 1 AS expected_snapshots
    FROM station_status
)

SELECT
    expected_snapshots,
    actual_snapshots,
    expected_snapshots - actual_snapshots
        AS snapshot_deficit,
    ROUND(
        actual_snapshots * 100.0 / expected_snapshots, 2
    ) AS coverage_percentage,
    ROUND(
        (expected_snapshots - actual_snapshots)
        * 100.0 / expected_snapshots, 2
    ) AS coverage_deficit_percentage
FROM collection_summary;


-- ---------------------------------------------------------------------
-- Source: 09_collection_gap_analysis.sql
-- ---------------------------------------------------------------------
-- Collection gap analysis using LAG()

WITH unique_snapshots AS (
    SELECT DISTINCT collection_time
    FROM station_status
    WHERE collection_time IS NOT NULL
),

collection_gaps AS (
    SELECT
        collection_time,
        LAG(collection_time) OVER (
            ORDER BY collection_time
        ) AS previous_collection_time
    FROM unique_snapshots
)

SELECT
    previous_collection_time,
    collection_time,
    collection_time - previous_collection_time
        AS collection_gap,
    ROUND(
        EXTRACT(EPOCH FROM
            (collection_time - previous_collection_time)
        ) / 60, 2
    ) AS gap_minutes
FROM collection_gaps
WHERE previous_collection_time IS NOT NULL
ORDER BY collection_gap DESC
LIMIT 10;


-- ---------------------------------------------------------------------
-- Source: 10_collection_gap_statistics.sql
-- ---------------------------------------------------------------------
-- StationPulse: Collection Gap Statistics Analysis

WITH unique_snapshots AS (
    SELECT DISTINCT collection_time
    FROM station_status
    WHERE collection_time IS NOT NULL
),

collection_gaps AS (
    SELECT
        collection_time,
        LAG(collection_time) OVER (
            ORDER BY collection_time
        ) AS previous_collection_time
    FROM unique_snapshots
),

gap_statistics AS (
    SELECT
        EXTRACT(EPOCH FROM
            (collection_time - previous_collection_time)
        ) / 60 AS gap_minutes
    FROM collection_gaps
    WHERE previous_collection_time IS NOT NULL
)

SELECT
    COUNT(*) AS total_gaps,

    ROUND(MIN(gap_minutes), 2)
        AS minimum_gap_minutes,

    ROUND(MAX(gap_minutes), 2)
        AS maximum_gap_minutes,

    ROUND(AVG(gap_minutes), 2)
        AS average_gap_minutes,

    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY gap_minutes)::NUMERIC,
        2
    ) AS median_gap_minutes,

    COUNT(*) FILTER (WHERE gap_minutes > 5)
        AS gaps_above_5_minutes,

    COUNT(*) FILTER (WHERE gap_minutes > 60)
        AS gaps_above_1_hour,

    COUNT(*) FILTER (WHERE gap_minutes > 1440)
        AS gaps_above_24_hours

FROM gap_statistics;


-- ---------------------------------------------------------------------
-- Source: 11_daily_collection_coverage.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 11
-- Daily Data Collection Coverage Analysis

WITH unique_snapshots AS (
    SELECT DISTINCT
        collection_time AT TIME ZONE 'America/New_York'
            AS local_time
    FROM station_status
    WHERE collection_time IS NOT NULL
),

collection_bounds AS (
    SELECT
        MIN(local_time) AS start_time,
        MAX(local_time) AS end_time
    FROM unique_snapshots
),

calendar AS (
    SELECT GENERATE_SERIES(
        start_time::DATE,
        end_time::DATE,
        INTERVAL '1 day'
    )::DATE AS collection_date
    FROM collection_bounds
),

actual_snapshots AS (
    SELECT
        local_time::DATE AS collection_date,
        COUNT(*) AS actual_snapshots
    FROM unique_snapshots
    GROUP BY local_time::DATE
),

daily_coverage AS (
    SELECT
        c.collection_date,

        CEIL(
            EXTRACT(EPOCH FROM (
                LEAST(
                    c.collection_date + INTERVAL '1 day',
                    b.end_time
                )
                -
                GREATEST(
                    c.collection_date::TIMESTAMP,
                    b.start_time
                )
            )) / 300
        )::INTEGER AS expected_snapshots,

        COALESCE(a.actual_snapshots, 0)
            AS actual_snapshots

    FROM calendar AS c

    CROSS JOIN collection_bounds AS b

    LEFT JOIN actual_snapshots AS a
        ON c.collection_date = a.collection_date
)

SELECT
    collection_date,
    expected_snapshots,
    actual_snapshots,

    expected_snapshots - actual_snapshots
        AS estimated_missing_snapshots,

    ROUND(
        actual_snapshots * 100.0 /
        NULLIF(expected_snapshots, 0),
        2
    ) AS coverage_percentage

FROM daily_coverage
ORDER BY collection_date;


-- ---------------------------------------------------------------------
-- Source: 12_hourly_collection_coverage.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 12
-- Hourly Snapshot Distribution Analysis

WITH unique_snapshots AS (
    SELECT DISTINCT
        collection_time AT TIME ZONE 'America/New_York'
            AS local_time
    FROM station_status
    WHERE collection_time IS NOT NULL
),

all_hours AS (
    SELECT GENERATE_SERIES(0, 23) AS hour
),

hourly_snapshots AS (
    SELECT
        EXTRACT(HOUR FROM local_time)::INTEGER AS hour,
        COUNT(*) AS actual_snapshots
    FROM unique_snapshots
    GROUP BY EXTRACT(HOUR FROM local_time)::INTEGER
)

SELECT
    h.hour,
    COALESCE(s.actual_snapshots, 0)
        AS actual_snapshots,

    ROUND(
        COALESCE(s.actual_snapshots, 0) * 100.0 /
        NULLIF(
            (SELECT COUNT(*) FROM unique_snapshots), 0
        ),
        2
    ) AS snapshot_distribution_percentage

FROM all_hours AS h

LEFT JOIN hourly_snapshots AS s
    ON h.hour = s.hour

ORDER BY h.hour;


-- ---------------------------------------------------------------------
-- Source: 13_hourly_shortage_analysis.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 13
-- Hourly Bike and Dock Shortage Analysis

SELECT
    EXTRACT(
        HOUR FROM collection_time
        AT TIME ZONE 'America/New_York'
    )::INTEGER AS hour,

    COUNT(DISTINCT collection_time)
        AS total_snapshots,

    COUNT(*) AS total_observations,

    SUM(is_bike_shortage)
        AS bike_shortage_observations,

    SUM(is_dock_shortage)
        AS dock_shortage_observations,

    ROUND(AVG(is_bike_shortage) * 100, 2)
        AS bike_shortage_rate,

    ROUND(AVG(is_dock_shortage) * 100, 2)
        AS dock_shortage_rate

FROM station_status

WHERE collection_time IS NOT NULL

GROUP BY 1
ORDER BY 1;


-- ---------------------------------------------------------------------
-- Source: 14_weekday_weekend_analysis.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 14
-- Weekday vs Weekend Shortage Analysis

WITH classified_days AS (
    SELECT
        collection_time,

        CASE
            WHEN EXTRACT(DOW FROM collection_time
                AT TIME ZONE 'America/New_York') IN (0, 6)
            THEN 'Weekend'
            ELSE 'Weekday'
        END AS day_type,

        is_bike_shortage,
        is_dock_shortage

    FROM station_status
    WHERE collection_time IS NOT NULL
)

SELECT
    day_type,

    COUNT(DISTINCT collection_time)
        AS total_snapshots,

    COUNT(*) AS total_observations,

    SUM(is_bike_shortage)
        AS bike_shortage_observations,

    SUM(is_dock_shortage)
        AS dock_shortage_observations,

    ROUND(AVG(is_bike_shortage) * 100, 2)
        AS bike_shortage_rate,

    ROUND(AVG(is_dock_shortage) * 100, 2)
        AS dock_shortage_rate

FROM classified_days

GROUP BY day_type
ORDER BY day_type;


-- ===================== SECTION E: STATION RISK, PRIORITY AND REUSABLE VIEWS =====================


-- ---------------------------------------------------------------------
-- Source: 15_station_risk_classification.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 15
-- Station Risk Classification

WITH station_metrics AS (
    SELECT
        station_id,

        COUNT(*) AS total_observations,

        SUM(is_bike_shortage)
            AS bike_shortage_observations,

        SUM(is_dock_shortage)
            AS dock_shortage_observations,

        AVG(is_bike_shortage) * 100
            AS bike_shortage_rate,

        AVG(is_dock_shortage) * 100
            AS dock_shortage_rate

    FROM station_status

    GROUP BY station_id

    HAVING COUNT(*) >= 200
)

SELECT
    station_id,
    total_observations,
    bike_shortage_observations,
    dock_shortage_observations,

    ROUND(bike_shortage_rate, 2)
        AS bike_shortage_rate,

    ROUND(dock_shortage_rate, 2)
        AS dock_shortage_rate,

    CASE
        WHEN bike_shortage_rate >= 10
             AND dock_shortage_rate >= 10
            THEN 'Dual Shortage Risk'

        WHEN bike_shortage_rate >= 10
            THEN 'Bike Shortage Risk'

        WHEN dock_shortage_rate >= 10
            THEN 'Dock Shortage Risk'

        ELSE 'Lower Risk'
    END AS risk_category

FROM station_metrics

ORDER BY station_id;


-- ---------------------------------------------------------------------
-- Source: 16_station_priority_ranking.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 16
-- Station Priority Ranking

WITH station_metrics AS (
    SELECT
        station_id,

        COUNT(*) AS total_observations,

        SUM(is_bike_shortage)
            AS bike_shortages,

        SUM(is_dock_shortage)
            AS dock_shortages,

        SUM(is_both_shortage)
            AS both_shortages,

        (
            SUM(is_bike_shortage)
            + SUM(is_dock_shortage)
            - SUM(is_both_shortage)
        ) * 100.0 / COUNT(*)
            AS overall_shortage_rate

    FROM station_status

    GROUP BY station_id

    HAVING COUNT(*) >= 200
)

SELECT
    station_id,
    total_observations,
    bike_shortages,
    dock_shortages,
    both_shortages,

    ROUND(overall_shortage_rate, 2)
        AS overall_shortage_rate,

    DENSE_RANK() OVER (
        ORDER BY overall_shortage_rate DESC
    ) AS priority_rank

FROM station_metrics

ORDER BY priority_rank, station_id;


-- ---------------------------------------------------------------------
-- Source: 17_01_overall_kpi_view.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 17.1
-- Overall Business KPI View

CREATE OR REPLACE VIEW vw_overall_kpis AS

SELECT
    COUNT(*) AS total_observations,

    COUNT(DISTINCT station_id)
        AS total_stations,

    COUNT(DISTINCT collection_time)
        AS total_snapshots,

    SUM(is_bike_shortage)
        AS bike_shortage_observations,

    SUM(is_dock_shortage)
        AS dock_shortage_observations,

    SUM(is_both_shortage)
        AS both_shortage_observations,

    ROUND(AVG(is_bike_shortage) * 100, 2)
        AS bike_shortage_rate,

    ROUND(AVG(is_dock_shortage) * 100, 2)
        AS dock_shortage_rate,

    ROUND(AVG(is_both_shortage) * 100, 2)
        AS both_shortage_rate

FROM station_status;


-- ---------------------------------------------------------------------
-- Source: 17_02_hourly_shortage_view.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 17.2
-- Hourly Shortage View

CREATE OR REPLACE VIEW vw_hourly_shortage AS

SELECT
    EXTRACT(HOUR FROM collection_time
        AT TIME ZONE 'America/New_York')::INTEGER
        AS hour,

    COUNT(DISTINCT collection_time)
        AS total_snapshots,

    COUNT(*) AS total_observations,

    SUM(is_bike_shortage)
        AS bike_shortage_observations,

    SUM(is_dock_shortage)
        AS dock_shortage_observations,

    ROUND(AVG(is_bike_shortage) * 100, 2)
        AS bike_shortage_rate,

    ROUND(AVG(is_dock_shortage) * 100, 2)
        AS dock_shortage_rate

FROM station_status

WHERE collection_time IS NOT NULL

GROUP BY hour;


-- ---------------------------------------------------------------------
-- Source: 17_03_weekday_weekend_view.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 17.3
-- Weekday vs Weekend View

CREATE OR REPLACE VIEW vw_weekday_weekend AS

WITH classified_days AS (
    SELECT
        collection_time,

        CASE
            WHEN EXTRACT(DOW FROM collection_time
                AT TIME ZONE 'America/New_York')
                IN (0, 6)
            THEN 'Weekend'
            ELSE 'Weekday'
        END AS day_type,

        is_bike_shortage,
        is_dock_shortage

    FROM station_status

    WHERE collection_time IS NOT NULL
)

SELECT
    day_type,

    COUNT(DISTINCT collection_time)
        AS total_snapshots,

    COUNT(*) AS total_observations,

    SUM(is_bike_shortage)
        AS bike_shortage_observations,

    SUM(is_dock_shortage)
        AS dock_shortage_observations,

    ROUND(AVG(is_bike_shortage) * 100, 2)
        AS bike_shortage_rate,

    ROUND(AVG(is_dock_shortage) * 100, 2)
        AS dock_shortage_rate

FROM classified_days

GROUP BY day_type;


-- ---------------------------------------------------------------------
-- Source: 17_04_station_risk_view.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 17.4
-- Station Risk Classification View

CREATE OR REPLACE VIEW vw_station_risk AS

WITH station_metrics AS (
    SELECT
        station_id,

        COUNT(*) AS total_observations,

        SUM(is_bike_shortage)
            AS bike_shortage_observations,

        SUM(is_dock_shortage)
            AS dock_shortage_observations,

        AVG(is_bike_shortage) * 100
            AS bike_shortage_rate,

        AVG(is_dock_shortage) * 100
            AS dock_shortage_rate

    FROM station_status

    GROUP BY station_id

    HAVING COUNT(*) >= 200
)

SELECT
    station_id,
    total_observations,
    bike_shortage_observations,
    dock_shortage_observations,

    ROUND(bike_shortage_rate, 2)
        AS bike_shortage_rate,

    ROUND(dock_shortage_rate, 2)
        AS dock_shortage_rate,

    CASE
        WHEN bike_shortage_rate >= 10
             AND dock_shortage_rate >= 10
            THEN 'Dual Shortage Risk'

        WHEN bike_shortage_rate >= 10
            THEN 'Bike Shortage Risk'

        WHEN dock_shortage_rate >= 10
            THEN 'Dock Shortage Risk'

        ELSE 'Lower Risk'
    END AS risk_category

FROM station_metrics;


-- ---------------------------------------------------------------------
-- Source: 17_05_station_priority_view.sql
-- ---------------------------------------------------------------------
-- StationPulse: Step 17.5
-- Station Priority Ranking View

CREATE OR REPLACE VIEW vw_station_priority AS

WITH station_metrics AS (
    SELECT
        station_id,

        COUNT(*) AS total_observations,

        SUM(is_bike_shortage)
            AS bike_shortages,

        SUM(is_dock_shortage)
            AS dock_shortages,

        SUM(is_both_shortage)
            AS both_shortages,

        (
            SUM(is_bike_shortage)
            + SUM(is_dock_shortage)
            - SUM(is_both_shortage)
        ) * 100.0 / COUNT(*)
            AS overall_shortage_rate

    FROM station_status

    GROUP BY station_id

    HAVING COUNT(*) >= 200
)

SELECT
    station_id,
    total_observations,
    bike_shortages,
    dock_shortages,
    both_shortages,

    ROUND(overall_shortage_rate, 2)
        AS overall_shortage_rate,

    DENSE_RANK() OVER (
        ORDER BY overall_shortage_rate DESC
    ) AS priority_rank

FROM station_metrics;


-- ===================== SECTION F: METADATA MATCHING AND STATION ENRICHMENT =====================


-- ---------------------------------------------------------------------
-- Source: 19_01_matched_stations.sql
-- ---------------------------------------------------------------------
SELECT COUNT(DISTINCT s.station_id) AS matched_stations
FROM station_status AS s
INNER JOIN station_metadata AS m
    ON s.station_id = m.station_id;


-- ---------------------------------------------------------------------
-- Source: 19_02_unmatched_stations.sql
-- ---------------------------------------------------------------------
SELECT DISTINCT s.station_id
FROM station_status AS s
LEFT JOIN station_metadata AS m
    ON s.station_id = m.station_id
WHERE m.station_id IS NULL;


-- ---------------------------------------------------------------------
-- Source: 19_03_metadata_join_preview.sql
-- ---------------------------------------------------------------------
SELECT
    s.*,
    m.station_name,
    m.latitude,
    m.longitude,
    m.capacity,
    m.region_id,
    m.station_type,
    m.metadata_collection_date
FROM station_status AS s
LEFT JOIN station_metadata AS m
    ON s.station_id = m.station_id
LIMIT 10;


-- ---------------------------------------------------------------------
-- Source: 19_04_join_validation.sql
-- ---------------------------------------------------------------------
SELECT
    COUNT(*) AS total_observations,
    COUNT(DISTINCT s.station_id) AS total_stations,
    COUNT(m.station_id) AS matched_observations,
    COUNT(*) - COUNT(m.station_id) AS unmatched_observations
FROM station_status AS s
LEFT JOIN station_metadata AS m
    ON s.station_id = m.station_id;


-- ---------------------------------------------------------------------
-- Source: 19_05_create_station_enriched_view.sql
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW public.vw_station_enriched AS
SELECT
    s.*,
    m.station_name,
    m.latitude,
    m.longitude,
    m.capacity,
    m.region_id,
    m.station_type,
    m.metadata_collection_date
FROM public.station_status AS s
LEFT JOIN public.station_metadata AS m
    ON s.station_id = m.station_id;


-- ===================== SECTION G: GEOGRAPHICAL RISK AND IQR THRESHOLDS =====================


-- ---------------------------------------------------------------------
-- Source: 20_01_geographical_coverage.sql
-- ---------------------------------------------------------------------
SELECT
    COUNT(DISTINCT station_id) AS total_stations,

    COUNT(DISTINCT CASE
        WHEN latitude BETWEEN -90 AND 90
        AND longitude BETWEEN -180 AND 180
        THEN station_id
    END) AS mappable_stations,

    COUNT(DISTINCT CASE
        WHEN latitude IS NULL
        OR longitude IS NULL
        OR latitude NOT BETWEEN -90 AND 90
        OR longitude NOT BETWEEN -180 AND 180
        THEN station_id
    END) AS unmappable_stations

FROM public.vw_station_enriched;


-- ---------------------------------------------------------------------
-- Source: 20_02_bike_shortage_hotspots.sql
-- ---------------------------------------------------------------------
SELECT
    station_id,
    station_name,
    latitude,
    longitude,
    COUNT(*) AS total_observations,

    SUM(CASE
        WHEN num_bikes_available = 0 THEN 1
        ELSE 0
    END) AS bike_shortage_observations,

    ROUND(
        100.0 * SUM(CASE
            WHEN num_bikes_available = 0 THEN 1
            ELSE 0
        END) / COUNT(*), 2
    ) AS bike_shortage_rate

FROM public.vw_station_enriched

WHERE is_installed = 1
AND is_renting = 1
AND latitude BETWEEN -90 AND 90
AND longitude BETWEEN -180 AND 180

GROUP BY
    station_id,
    station_name,
    latitude,
    longitude

HAVING COUNT(*) >= 200

ORDER BY bike_shortage_rate DESC

LIMIT 10;


-- ---------------------------------------------------------------------
-- Source: 20_04_combined_geographical_risk.sql
-- ---------------------------------------------------------------------
SELECT
    station_id,
    station_name,
    latitude,
    longitude,
    capacity,

    COUNT(*) AS total_observations,

    COUNT(*) FILTER (
        WHERE num_bikes_available = 0
    ) AS bike_shortage_observations,

    COUNT(*) FILTER (
        WHERE num_docks_available = 0
    ) AS dock_shortage_observations,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE num_bikes_available = 0
        ) / COUNT(*), 2
    ) AS bike_shortage_rate,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE num_docks_available = 0
        ) / COUNT(*), 2
    ) AS dock_shortage_rate

FROM public.vw_station_enriched

WHERE is_installed = 1
AND is_renting = 1
AND is_returning = 1
AND latitude BETWEEN -90 AND 90
AND longitude BETWEEN -180 AND 180

GROUP BY
    station_id,
    station_name,
    latitude,
    longitude,
    capacity

HAVING COUNT(*) >= 200

ORDER BY bike_shortage_rate DESC;


-- ---------------------------------------------------------------------
-- Source: 20_05_station_risk_thresholds.sq.sql
-- ---------------------------------------------------------------------
WITH station_rates AS (

    SELECT
        station_id,

        100.0 * COUNT(*) FILTER (
            WHERE num_bikes_available = 0
        ) / COUNT(*) AS bike_shortage_rate,

        100.0 * COUNT(*) FILTER (
            WHERE num_docks_available = 0
        ) / COUNT(*) AS dock_shortage_rate

    FROM public.vw_station_enriched

    WHERE is_installed = 1
    AND is_renting = 1
    AND is_returning = 1
    AND latitude BETWEEN -90 AND 90
    AND longitude BETWEEN -180 AND 180

    GROUP BY station_id

    HAVING COUNT(*) >= 200

),

quartiles AS (

    SELECT
        COUNT(*) AS total_eligible_stations,

        PERCENTILE_CONT(0.25)
        WITHIN GROUP (
            ORDER BY bike_shortage_rate
        ) AS bike_q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (
            ORDER BY bike_shortage_rate
        ) AS bike_q3,

        PERCENTILE_CONT(0.25)
        WITHIN GROUP (
            ORDER BY dock_shortage_rate
        ) AS dock_q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (
            ORDER BY dock_shortage_rate
        ) AS dock_q3

    FROM station_rates

)

SELECT
    total_eligible_stations,

    ROUND(bike_q1::NUMERIC, 2) AS bike_q1,
    ROUND(bike_q3::NUMERIC, 2) AS bike_q3,

    ROUND((bike_q3 - bike_q1)::NUMERIC, 2)
        AS bike_iqr,

    ROUND(
        (bike_q3 + 1.5 * (bike_q3 - bike_q1))::NUMERIC,
        2
    ) AS bike_upper_threshold,

    ROUND(dock_q1::NUMERIC, 2) AS dock_q1,
    ROUND(dock_q3::NUMERIC, 2) AS dock_q3,

    ROUND((dock_q3 - dock_q1)::NUMERIC, 2)
        AS dock_iqr,

    ROUND(
        (dock_q3 + 1.5 * (dock_q3 - dock_q1))::NUMERIC,
        2
    ) AS dock_upper_threshold

FROM quartiles;


-- ---------------------------------------------------------------------
-- Source: 20_06_station_risk_classification.sql
-- ---------------------------------------------------------------------
WITH station_rates AS (

    SELECT
        station_id,
        station_name,
        latitude,
        longitude,
        capacity,

        COUNT(*) AS total_observations,

        100.0 * COUNT(*) FILTER (
            WHERE num_bikes_available = 0
        ) / COUNT(*) AS bike_rate,

        100.0 * COUNT(*) FILTER (
            WHERE num_docks_available = 0
        ) / COUNT(*) AS dock_rate

    FROM public.vw_station_enriched

    WHERE is_installed = 1
    AND is_renting = 1
    AND is_returning = 1
    AND latitude BETWEEN -90 AND 90
    AND longitude BETWEEN -180 AND 180

    GROUP BY
        station_id,
        station_name,
        latitude,
        longitude,
        capacity

    HAVING COUNT(*) >= 200

),

quartiles AS (

    SELECT
        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY bike_rate) AS bike_q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY bike_rate) AS bike_q3,

        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY dock_rate) AS dock_q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY dock_rate) AS dock_q3

    FROM station_rates

),

thresholds AS (

    SELECT
        bike_q3 + 1.5 * (bike_q3 - bike_q1)
            AS bike_threshold,

        dock_q3 + 1.5 * (dock_q3 - dock_q1)
            AS dock_threshold

    FROM quartiles

)

SELECT
    s.station_id,
    s.station_name,
    s.latitude,
    s.longitude,
    s.capacity,
    s.total_observations,

    ROUND(s.bike_rate, 2) AS bike_shortage_rate,
    ROUND(s.dock_rate, 2) AS dock_shortage_rate,

    CASE
        WHEN s.bike_rate > t.bike_threshold
         AND s.dock_rate > t.dock_threshold
            THEN 'Both Risks'

        WHEN s.bike_rate > t.bike_threshold
            THEN 'Bike Risk Only'

        WHEN s.dock_rate > t.dock_threshold
            THEN 'Dock Risk Only'

        ELSE 'Neither High Risk'

    END AS risk_category

FROM station_rates AS s
CROSS JOIN thresholds AS t

ORDER BY s.bike_rate DESC;


-- ---------------------------------------------------------------------
-- Source: 20_07_create_geographical_risk_view.sql
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW public.vw_geographical_risk AS

WITH station_rates AS (

    SELECT
        station_id,
        station_name,
        latitude,
        longitude,
        capacity,

        COUNT(*) AS total_observations,

        100.0 * COUNT(*) FILTER (
            WHERE num_bikes_available = 0
        ) / COUNT(*) AS bike_rate,

        100.0 * COUNT(*) FILTER (
            WHERE num_docks_available = 0
        ) / COUNT(*) AS dock_rate

    FROM public.vw_station_enriched

    WHERE is_installed = 1
    AND is_renting = 1
    AND is_returning = 1
    AND latitude BETWEEN -90 AND 90
    AND longitude BETWEEN -180 AND 180

    GROUP BY
        station_id,
        station_name,
        latitude,
        longitude,
        capacity

    HAVING COUNT(*) >= 200

),

quartiles AS (

    SELECT
        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY bike_rate) AS bike_q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY bike_rate) AS bike_q3,

        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY dock_rate) AS dock_q1,

        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY dock_rate) AS dock_q3

    FROM station_rates

),

thresholds AS (

    SELECT
        bike_q3 + 1.5 * (bike_q3 - bike_q1)
            AS bike_threshold,

        dock_q3 + 1.5 * (dock_q3 - dock_q1)
            AS dock_threshold

    FROM quartiles

)

SELECT
    s.station_id,
    s.station_name,
    s.latitude,
    s.longitude,
    s.capacity,
    s.total_observations,

    ROUND(s.bike_rate, 2) AS bike_shortage_rate,
    ROUND(s.dock_rate, 2) AS dock_shortage_rate,

    CASE
        WHEN s.bike_rate > t.bike_threshold
         AND s.dock_rate > t.dock_threshold
            THEN 'Both Risks'

        WHEN s.bike_rate > t.bike_threshold
            THEN 'Bike Risk Only'

        WHEN s.dock_rate > t.dock_threshold
            THEN 'Dock Risk Only'

        ELSE 'Neither High Risk'

    END AS risk_category

FROM station_rates AS s
CROSS JOIN thresholds AS t;


-- ===================== SECTION H: FINAL KPIs, CORRELATION AND VALIDATION =====================


-- ---------------------------------------------------------------------
-- Source: station_pulse_final_sql.sql
-- ---------------------------------------------------------------------
-- =====================================================
-- STATIONPULSE - FINAL SQL ANALYSIS
-- Database: stationpulse
-- =====================================================


-- =====================================================
-- STEP 20.8: RISK CATEGORY DISTRIBUTION
-- =====================================================

-- Purpose:
-- Find the number and percentage of stations
-- belonging to each risk category.

-- GROUP BY groups stations by risk category.
-- COUNT(*) counts stations in each category.
-- SUM(COUNT(*)) OVER() calculates the total
-- number of eligible stations across all categories.

SELECT
    risk_category,
    COUNT(*) AS total_stations,
    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (), 2
    ) AS station_percentage
FROM public.vw_geographical_risk
GROUP BY risk_category
ORDER BY total_stations DESC;

-- Save SQL:
-- 20_08_risk_category_distribution.sql

-- Save CSV:
-- 20_08_risk_category_distribution.csv

-- Validation:
-- Total station count should be 2437.
-- Percentages should add up to approximately 100%.



-- =====================================================
-- STEP 20.9: HIGH-RISK STATION KPIs
-- =====================================================

-- Purpose:
-- Calculate important business KPIs for Power BI.

-- FILTER counts only rows satisfying a condition.
-- IN checks whether a value belongs to a given list.

-- Bike high-risk stations include:
-- Bike Risk Only and Both Risks.

-- Dock high-risk stations include:
-- Dock Risk Only and Both Risks.

SELECT
    COUNT(*) AS total_eligible_stations,

    COUNT(*) FILTER (
        WHERE risk_category IN (
            'Bike Risk Only', 'Both Risks'
        )
    ) AS high_bike_risk_stations,

    COUNT(*) FILTER (
        WHERE risk_category IN (
            'Dock Risk Only', 'Both Risks'
        )
    ) AS high_dock_risk_stations,

    COUNT(*) FILTER (
        WHERE risk_category = 'Both Risks'
    ) AS both_risk_stations,

    COUNT(*) FILTER (
        WHERE risk_category <> 'Neither High Risk'
    ) AS total_high_risk_stations,

    COUNT(*) FILTER (
        WHERE risk_category = 'Neither High Risk'
    ) AS neither_high_risk_stations,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE risk_category <> 'Neither High Risk'
        ) / NULLIF(COUNT(*), 0), 2
    ) AS high_risk_station_percentage

FROM public.vw_geographical_risk;

-- Save SQL:
-- 20_09_high_risk_station_kpis.sql

-- Save CSV:
-- 20_09_high_risk_station_kpis.csv

-- Expected output: One row.
-- NULLIF prevents division by zero.



-- =====================================================
-- STEP 20.10: STATIONS EXPERIENCING BOTH RISKS
-- =====================================================

-- Purpose:
-- Identify stations that experience unusually high
-- bike shortage and dock shortage rates.

-- These stations may require further investigation
-- and improved bike redistribution planning.

SELECT
    station_id,
    station_name,
    latitude,
    longitude,
    capacity,
    total_observations,
    bike_shortage_rate,
    dock_shortage_rate,
    risk_category

FROM public.vw_geographical_risk

WHERE risk_category = 'Both Risks'

ORDER BY
    bike_shortage_rate DESC,
    dock_shortage_rate DESC;

-- Save SQL:
-- 20_10_both_risk_stations.sql

-- Save CSV:
-- 20_10_both_risk_stations.csv

-- Note:
-- Both Risks does not mean simultaneous shortages.
-- It means both individual rates exceed thresholds.



-- =====================================================
-- STEP 20.11: CAPACITY VS SHORTAGE CORRELATION
-- =====================================================

-- Purpose:
-- Investigate whether station capacity is associated
-- with bike shortage and dock shortage rates.

-- CORR() calculates Pearson correlation.
-- Correlation ranges from -1 to +1.

-- Positive: Both variables tend to increase together.
-- Negative: One tends to decrease as the other increases.
-- Near zero: Weak or no linear relationship.

-- Exclude zero and missing capacity values.

SELECT
    COUNT(*) AS stations_analyzed,

    ROUND(
        CORR(
            capacity::DOUBLE PRECISION,
            bike_shortage_rate::DOUBLE PRECISION
        )::NUMERIC, 4
    ) AS capacity_bike_correlation,

    ROUND(
        CORR(
            capacity::DOUBLE PRECISION,
            dock_shortage_rate::DOUBLE PRECISION
        )::NUMERIC, 4
    ) AS capacity_dock_correlation

FROM public.vw_geographical_risk

WHERE capacity > 0
AND bike_shortage_rate IS NOT NULL
AND dock_shortage_rate IS NOT NULL;

-- Save SQL:
-- 20_11_capacity_shortage_correlation.sql

-- Save CSV:
-- 20_11_capacity_shortage_correlation.csv

-- Expected output: One row.
-- Correlation does not prove causation.
-- Capacity comes from current station metadata.
-- Shortage rates come from historical observations.



-- =====================================================
-- STEP 21.1: FINAL METADATA JOIN VALIDATION
-- =====================================================

-- Purpose:
-- Ensure that joining station metadata did not
-- accidentally increase or decrease historical rows.

WITH original_data AS (

    SELECT
        COUNT(*) AS original_rows,
        COUNT(DISTINCT station_id) AS original_stations
    FROM public.station_status

),

enriched_data AS (

    SELECT
        COUNT(*) AS enriched_rows,
        COUNT(DISTINCT station_id) AS enriched_stations
    FROM public.vw_station_enriched

)

SELECT
    original_rows,
    enriched_rows,
    original_stations,
    enriched_stations,

    CASE
        WHEN original_rows = enriched_rows
         AND original_stations = enriched_stations
        THEN 'PASS'
        ELSE 'FAIL'
    END AS join_validation

FROM original_data
CROSS JOIN enriched_data;

-- Save SQL:
-- 21_01_metadata_join_validation.sql

-- Save CSV:
-- 21_01_metadata_join_validation.csv

-- Expected:
-- Original rows: 675099
-- Enriched rows: 675099
-- Original stations: 2477
-- Enriched stations: 2477
-- Join validation: PASS



-- =====================================================
-- STEP 21.2: GEOGRAPHICAL RISK VIEW VALIDATION
-- =====================================================

-- Purpose:
-- Ensure the geographical risk view contains
-- exactly one row per eligible station.

-- Also check observation counts and coordinates.

SELECT
    COUNT(*) AS total_rows,

    COUNT(DISTINCT station_id) AS unique_stations,

    COUNT(*) - COUNT(DISTINCT station_id)
        AS duplicate_or_missing_id_rows,

    COUNT(*) FILTER (
        WHERE total_observations < 200
        OR total_observations IS NULL
    ) AS insufficient_observation_stations,

    COUNT(*) FILTER (
        WHERE latitude IS NULL
        OR longitude IS NULL
        OR latitude NOT BETWEEN -90 AND 90
        OR longitude NOT BETWEEN -180 AND 180
    ) AS invalid_coordinate_stations,

    COUNT(*) FILTER (
        WHERE bike_shortage_rate NOT BETWEEN 0 AND 100
        OR dock_shortage_rate NOT BETWEEN 0 AND 100
        OR bike_shortage_rate IS NULL
        OR dock_shortage_rate IS NULL
    ) AS invalid_shortage_rate_stations

FROM public.vw_geographical_risk;

-- Save SQL:
-- 21_02_geographical_risk_validation.sql

-- Save CSV:
-- 21_02_geographical_risk_validation.csv

-- Expected:
-- Total rows: 2437
-- Unique stations: 2437
-- Duplicate or missing ID rows: 0
-- Insufficient observation stations: 0
-- Invalid coordinate stations: 0
-- Invalid shortage rate stations: 0



-- =====================================================
-- STEP 21.3: RISK CLASSIFICATION VALIDATION
-- =====================================================

-- Purpose:
-- Ensure every eligible station belongs to one
-- of our four defined risk categories.

WITH validation AS (

    SELECT
        COUNT(*) AS total_stations,

        COUNT(*) FILTER (
            WHERE risk_category = 'Bike Risk Only'
        ) AS bike_only,

        COUNT(*) FILTER (
            WHERE risk_category = 'Dock Risk Only'
        ) AS dock_only,

        COUNT(*) FILTER (
            WHERE risk_category = 'Both Risks'
        ) AS both_risks,

        COUNT(*) FILTER (
            WHERE risk_category = 'Neither High Risk'
        ) AS neither_high_risk

    FROM public.vw_geographical_risk

)

SELECT
    *,

    bike_only + dock_only +
    both_risks + neither_high_risk
        AS classified_stations,

    total_stations - (
        bike_only + dock_only +
        both_risks + neither_high_risk
    ) AS unclassified_stations,

    CASE
        WHEN total_stations > 0
         AND total_stations = (
            bike_only + dock_only +
            both_risks + neither_high_risk
        )
        THEN 'PASS'
        ELSE 'FAIL'
    END AS classification_validation

FROM validation;

-- Save SQL:
-- 21_03_risk_classification_validation.sql

-- Save CSV:
-- 21_03_risk_classification_validation.csv

-- Expected:
-- Total stations: 2437
-- Classified stations: 2437
-- Unclassified stations: 0
-- Classification validation: PASS



-- =====================================================
-- STEP 21.4: FINAL SQL VIEWS VERIFICATION
-- =====================================================

-- Purpose:
-- Check whether all our seven SQL views
-- are available in the public schema.

SELECT
    table_schema,
    table_name AS view_name

FROM information_schema.views

WHERE table_schema = 'public'
AND table_name IN (
    'vw_overall_kpis',
    'vw_hourly_shortage',
    'vw_weekday_weekend',
    'vw_station_risk',
    'vw_station_priority',
    'vw_station_enriched',
    'vw_geographical_risk'
)

ORDER BY table_name;

-- Save SQL:
-- 21_04_final_views_verification.sql

-- Save CSV:
-- 21_04_final_views_verification.csv

-- Expected: Seven rows.


-- =====================================================
-- END OF FINAL SQL ANALYSIS
-- =====================================================


-- ===================== SECTION I: OPTIONAL ONE-TABLE FINAL REPORT =====================

-- The following original report repeats steps 20.8-21.3 in one result.
-- Run it by selecting its WITH ... SELECT statement (without removing
-- anything else) after the views are created. It is commented out here
-- to avoid running the same expensive analyses twice by default.
-- Requires PostgreSQL 12+ for MATERIALIZED CTE.
 /*

-- =====================================================
-- STATIONPULSE - CONSOLIDATED FINAL SQL ANALYSIS
-- Database: stationpulse
-- Execute the entire code together.
-- Only one output table will be generated.
-- =====================================================

WITH risk_data AS MATERIALIZED (

    SELECT *
    FROM public.vw_geographical_risk

),

-- =====================================================
-- STEP 20.8: RISK CATEGORY DISTRIBUTION
-- =====================================================

risk_distribution AS (

    SELECT
        risk_category,
        COUNT(*) AS total_stations,

        ROUND(
            100.0 * COUNT(*) /
            SUM(COUNT(*)) OVER (), 2
        ) AS station_percentage

    FROM risk_data
    GROUP BY risk_category

),

-- =====================================================
-- STEP 20.9: HIGH-RISK STATION KPIs
-- =====================================================

risk_kpis AS (

    SELECT
        COUNT(*) AS total_eligible_stations,

        COUNT(*) FILTER (
            WHERE risk_category IN (
                'Bike Risk Only', 'Both Risks'
            )
        ) AS high_bike_risk_stations,

        COUNT(*) FILTER (
            WHERE risk_category IN (
                'Dock Risk Only', 'Both Risks'
            )
        ) AS high_dock_risk_stations,

        COUNT(*) FILTER (
            WHERE risk_category = 'Both Risks'
        ) AS both_risk_stations,

        COUNT(*) FILTER (
            WHERE risk_category IN (
                'Bike Risk Only',
                'Dock Risk Only',
                'Both Risks'
            )
        ) AS total_high_risk_stations,

        COUNT(*) FILTER (
            WHERE risk_category = 'Neither High Risk'
        ) AS neither_high_risk_stations,

        ROUND(
            100.0 * COUNT(*) FILTER (
                WHERE risk_category IN (
                    'Bike Risk Only',
                    'Dock Risk Only',
                    'Both Risks'
                )
            ) / NULLIF(COUNT(*), 0), 2
        ) AS high_risk_station_percentage

    FROM risk_data

),

-- =====================================================
-- STEP 20.10: STATIONS EXPERIENCING BOTH RISKS
-- =====================================================

both_risk_details AS (

    SELECT
        station_id,
        station_name,
        latitude,
        longitude,
        capacity,
        total_observations,
        bike_shortage_rate,
        dock_shortage_rate,
        risk_category

    FROM risk_data

    WHERE risk_category = 'Both Risks'

),

-- =====================================================
-- STEP 20.11: CAPACITY VS SHORTAGE CORRELATION
-- =====================================================

capacity_correlation AS (

    SELECT
        COUNT(*) AS stations_analyzed,

        ROUND(
            CORR(
                capacity::DOUBLE PRECISION,
                bike_shortage_rate::DOUBLE PRECISION
            )::NUMERIC, 4
        ) AS capacity_bike_correlation,

        ROUND(
            CORR(
                capacity::DOUBLE PRECISION,
                dock_shortage_rate::DOUBLE PRECISION
            )::NUMERIC, 4
        ) AS capacity_dock_correlation

    FROM risk_data

    WHERE capacity > 0
    AND bike_shortage_rate IS NOT NULL
    AND dock_shortage_rate IS NOT NULL

),

-- =====================================================
-- STEP 21.1: METADATA JOIN VALIDATION
-- =====================================================

original_data AS (

    SELECT
        COUNT(*) AS original_rows,
        COUNT(DISTINCT station_id) AS original_stations

    FROM public.station_status

),

enriched_data AS (

    SELECT
        COUNT(*) AS enriched_rows,
        COUNT(DISTINCT station_id) AS enriched_stations

    FROM public.vw_station_enriched

),

join_validation AS (

    SELECT
        original_rows,
        enriched_rows,
        original_stations,
        enriched_stations,

        CASE
            WHEN original_rows = enriched_rows
             AND original_stations = enriched_stations
             AND original_rows > 0
            THEN 'PASS'
            ELSE 'FAIL'
        END AS validation_status

    FROM original_data
    CROSS JOIN enriched_data

),

-- =====================================================
-- STEP 21.2: GEOGRAPHICAL RISK VIEW VALIDATION
-- =====================================================

geographical_validation AS (

    SELECT
        COUNT(*) AS total_rows,

        COUNT(DISTINCT station_id)
            AS unique_stations,

        COUNT(*) - COUNT(DISTINCT station_id)
            AS duplicate_or_missing_id_rows,

        COUNT(*) FILTER (
            WHERE total_observations < 200
            OR total_observations IS NULL
        ) AS insufficient_observation_stations,

        COUNT(*) FILTER (
            WHERE latitude IS NULL
            OR longitude IS NULL
            OR latitude NOT BETWEEN -90 AND 90
            OR longitude NOT BETWEEN -180 AND 180
        ) AS invalid_coordinate_stations,

        COUNT(*) FILTER (
            WHERE bike_shortage_rate NOT BETWEEN 0 AND 100
            OR dock_shortage_rate NOT BETWEEN 0 AND 100
            OR bike_shortage_rate IS NULL
            OR dock_shortage_rate IS NULL
        ) AS invalid_shortage_rate_stations

    FROM risk_data

),

-- =====================================================
-- STEP 21.3: RISK CLASSIFICATION VALIDATION
-- =====================================================

classification_validation AS (

    SELECT
        COUNT(*) AS total_stations,

        COUNT(*) FILTER (
            WHERE risk_category IN (
                'Bike Risk Only',
                'Dock Risk Only',
                'Both Risks',
                'Neither High Risk'
            )
        ) AS classified_stations,

        COUNT(*) FILTER (
            WHERE risk_category IS NULL
            OR risk_category NOT IN (
                'Bike Risk Only',
                'Dock Risk Only',
                'Both Risks',
                'Neither High Risk'
            )
        ) AS unclassified_stations

    FROM risk_data

),

-- =====================================================
-- COMBINE ALL RESULTS INTO ONE OUTPUT
-- =====================================================

final_results AS (

    SELECT
        '20.8' AS step,
        'Risk Category Distribution' AS analysis,
        risk_category AS metric,
        total_stations::TEXT AS result,
        station_percentage::TEXT || '%' AS details

    FROM risk_distribution

    UNION ALL

    SELECT
        '20.9',
        'High Risk KPIs',
        k.key,
        k.value,
        NULL::TEXT

    FROM risk_kpis
    CROSS JOIN LATERAL
        JSONB_EACH_TEXT(TO_JSONB(risk_kpis)) AS k

    UNION ALL

    SELECT
        '20.10',
        'Both Risk Stations',
        'Total Both Risk Stations',
        COUNT(*)::TEXT,
        NULL::TEXT

    FROM both_risk_details

    UNION ALL

    SELECT
        '20.10',
        'Both Risk Stations',
        station_id,
        station_name,
        TO_JSONB(both_risk_details)::TEXT

    FROM both_risk_details

    UNION ALL

    SELECT
        '20.11',
        'Capacity Correlation',
        c.key,
        c.value,
        NULL::TEXT

    FROM capacity_correlation
    CROSS JOIN LATERAL
        JSONB_EACH_TEXT(
            TO_JSONB(capacity_correlation)
        ) AS c

    UNION ALL

    SELECT
        '21.1',
        'Metadata Join Validation',
        j.key,
        j.value,
        NULL::TEXT

    FROM join_validation
    CROSS JOIN LATERAL
        JSONB_EACH_TEXT(
            TO_JSONB(join_validation)
        ) AS j

    UNION ALL

    SELECT
        '21.2',
        'Geographical Risk Validation',
        g.key,
        g.value,
        NULL::TEXT

    FROM geographical_validation
    CROSS JOIN LATERAL
        JSONB_EACH_TEXT(
            TO_JSONB(geographical_validation)
        ) AS g

    UNION ALL

    SELECT
        '21.3',
        'Risk Classification Validation',
        v.key,
        v.value,
        NULL::TEXT

    FROM classification_validation
    CROSS JOIN LATERAL
        JSONB_EACH_TEXT(
            TO_JSONB(classification_validation)
        ) AS v

    UNION ALL

    SELECT
        '21.3',
        'Risk Classification Validation',
        'Validation Status',

        CASE
            WHEN total_stations = classified_stations
             AND unclassified_stations = 0
             AND total_stations > 0
            THEN 'PASS'
            ELSE 'FAIL'
        END,

        NULL::TEXT

    FROM classification_validation

)

SELECT
    step,
    analysis,
    metric,
    result,
    details

FROM final_results

ORDER BY
    SPLIT_PART(step, '.', 1)::INTEGER,
    SPLIT_PART(step, '.', 2)::INTEGER,
    metric;

-- =====================================================
-- END OF STATIONPULSE FINAL SQL ANALYSIS
-- =====================================================

*/
-- END OF STATIONPULSE COMPLETE SQL ANALYSIS
