-- 03_service_by_hour.sql
-- Question: how is service distributed across a normal weekday?
-- Reference day: Wednesday 16 Dec 2026. A trip's start hour is the hour
-- of its earliest departure.

-- Trips starting per hour (national)
WITH weekday_services AS (
    SELECT service_id
    FROM calendar
    WHERE wednesday = 1 AND start_date <= 20261216 AND end_date >= 20261216
),
trip_start AS (
    SELECT trip_id, MIN(departure_time) AS start_time
    FROM stop_times
    GROUP BY trip_id
)
SELECT
    CAST(split_part(ts.start_time, ':', 1) AS INTEGER) AS hour,
    COUNT(*) AS trips_starting
FROM trips t
JOIN weekday_services ws ON t.service_id = ws.service_id
JOIN trip_start ts       ON ts.trip_id   = t.trip_id
GROUP BY hour
ORDER BY hour;


-- Night service (00:00-04:59) by city, measured at each stop.
-- Note: this definition mixes late-night and very early morning service.
WITH weekday_services AS (
    SELECT service_id
    FROM calendar
    WHERE wednesday = 1 AND start_date <= 20261216 AND end_date >= 20261216
),
city_stop_times AS (
    -- Every stop event of a weekday trip, with its city and hour
    SELECT
        s.city,
        t.trip_id,
        CAST(split_part(st.departure_time, ':', 1) AS INTEGER) AS hour
    FROM trips t
    JOIN weekday_services ws ON t.service_id = ws.service_id
    JOIN stop_times st       ON st.trip_id   = t.trip_id
    JOIN stops_with_city s   ON s.stop_id    = st.stop_id
)
SELECT
    city,
    COUNT(DISTINCT trip_id)                                           AS total_trips,
    COUNT(DISTINCT trip_id) FILTER (WHERE hour >= 24 OR hour < 5)     AS night_trips,
    ROUND(100.0 * night_trips / total_trips, 1)                       AS night_pct
FROM city_stop_times
GROUP BY city
ORDER BY night_trips DESC
LIMIT 20;


-- Refined: split night into late night (00:00-03:59) and early morning (04:00-04:59).
-- Hypothesis tested and rejected: Haredi cities' night service is NOT early-morning
-- commuting (they have 0 trips between 04:00 and 05:00); it is genuine late-night service.
WITH weekday_services AS (
    SELECT service_id
    FROM calendar
    WHERE wednesday = 1 AND start_date <= 20261216 AND end_date >= 20261216
),
city_stop_times AS (
    SELECT
        s.city,
        t.trip_id,
        CAST(split_part(st.departure_time, ':', 1) AS INTEGER) % 24 AS hour
    FROM trips t
    JOIN weekday_services ws ON t.service_id = ws.service_id
    JOIN stop_times st       ON st.trip_id   = t.trip_id
    JOIN stops_with_city s   ON s.stop_id    = st.stop_id
)
SELECT
    city,
    COUNT(DISTINCT trip_id)                               AS total_trips,
    COUNT(DISTINCT trip_id) FILTER (WHERE hour < 4)       AS late_night_trips,
    COUNT(DISTINCT trip_id) FILTER (WHERE hour = 4)       AS early_morning_trips,
    ROUND(100.0 * late_night_trips / total_trips, 1)      AS late_night_pct
FROM city_stop_times
GROUP BY city
ORDER BY late_night_trips DESC
LIMIT 20;