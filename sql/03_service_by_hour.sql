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