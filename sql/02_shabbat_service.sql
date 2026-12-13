-- 02_shabbat_service.sql
-- Question: how much public transport service does each city keep during Shabbat?
--
-- Method:
--   * City is extracted from stops.stop_desc with a regex (100% coverage).
--   * A normal weekday (Wed 16 Dec 2026) is compared with the following
--     Saturday (19 Dec 2026), using calendar validity dates.
--   * Saturday trips starting before 17:00 are counted as "during Shabbat";
--     later trips as "after Shabbat" (Shabbat ends ~17:15-17:30 in mid-December).
--     This cutoff is an assumption.
--   * Each trip is counted once per city it serves.

-- Reusable view: stops with their city
CREATE OR REPLACE VIEW stops_with_city AS
SELECT
    *,
    regexp_extract(stop_desc, 'עיר: (.*?) רציף:', 1) AS city
FROM stops;

-- First attempt: weekday vs. whole Saturday.
-- Misleading: Haredi cities (Bnei Brak, Beitar Illit) showed 22-30% Saturday
-- service, which turned out to be Saturday-night service after Shabbat ends.
WITH service_days AS (
    SELECT service_id, 'weekday' AS day_type
    FROM calendar
    WHERE wednesday = 1 AND start_date <= 20261216 AND end_date >= 20261216
    UNION ALL
    SELECT service_id, 'saturday' AS day_type
    FROM calendar
    WHERE saturday = 1 AND start_date <= 20261219 AND end_date >= 20261219
),
city_trips AS (
    SELECT DISTINCT s.city, t.trip_id, sd.day_type
    FROM service_days sd
    JOIN trips t           ON t.service_id = sd.service_id
    JOIN stop_times st     ON st.trip_id   = t.trip_id
    JOIN stops_with_city s ON s.stop_id    = st.stop_id
)
SELECT
    city,
    COUNT(*) FILTER (WHERE day_type = 'weekday')  AS weekday_trips,
    COUNT(*) FILTER (WHERE day_type = 'saturday') AS saturday_trips,
    ROUND(100.0 * saturday_trips / weekday_trips, 1) AS saturday_pct
FROM city_trips
GROUP BY city
ORDER BY weekday_trips DESC
LIMIT 30;

-- Refined: split Saturday into during Shabbat vs. after Shabbat.
WITH service_days AS (
    SELECT service_id, 'weekday' AS day_type
    FROM calendar
    WHERE wednesday = 1 AND start_date <= 20261216 AND end_date >= 20261216
    UNION ALL
    SELECT service_id, 'saturday' AS day_type
    FROM calendar
    WHERE saturday = 1 AND start_date <= 20261219 AND end_date >= 20261219
),
trip_start AS (
    -- Departure time of each trip = earliest departure among its stops
    SELECT trip_id, MIN(departure_time) AS start_time
    FROM stop_times
    GROUP BY trip_id
),
city_trips AS (
    SELECT DISTINCT
        s.city,
        t.trip_id,
        CASE
            WHEN sd.day_type = 'weekday'    THEN 'weekday'
            WHEN ts.start_time < '17:00:00' THEN 'shabbat'
            ELSE 'after_shabbat'
        END AS period
    FROM service_days sd
    JOIN trips t           ON t.service_id = sd.service_id
    JOIN trip_start ts     ON ts.trip_id   = t.trip_id
    JOIN stop_times st     ON st.trip_id   = t.trip_id
    JOIN stops_with_city s ON s.stop_id    = st.stop_id
)
SELECT
    city,
    COUNT(*) FILTER (WHERE period = 'weekday')       AS weekday_trips,
    COUNT(*) FILTER (WHERE period = 'shabbat')       AS shabbat_trips,
    COUNT(*) FILTER (WHERE period = 'after_shabbat') AS after_shabbat_trips,
    ROUND(100.0 * shabbat_trips / weekday_trips, 1)  AS shabbat_pct
FROM city_trips
GROUP BY city
ORDER BY weekday_trips DESC
LIMIT 30;


-- Which operators provide service during Shabbat in the exception cities?
-- Confirms the hypotheses: service comes from operators serving Arab towns
-- and East Jerusalem, plus limited Haifa-area service.
WITH saturday_services AS (
    SELECT service_id
    FROM calendar
    WHERE saturday = 1 AND start_date <= 20261219 AND end_date >= 20261219
),
trip_start AS (
    SELECT trip_id, MIN(departure_time) AS start_time
    FROM stop_times
    GROUP BY trip_id
),
shabbat_trips AS (
    -- Saturday trips that start before 17:00 (during Shabbat)
    SELECT t.trip_id, t.route_id
    FROM trips t
    JOIN saturday_services ss ON t.service_id = ss.service_id
    JOIN trip_start ts        ON ts.trip_id   = t.trip_id
    WHERE ts.start_time < '17:00:00'
),
city_shabbat AS (
    SELECT DISTINCT s.city, sh.trip_id, sh.route_id
    FROM shabbat_trips sh
    JOIN stop_times st     ON st.trip_id = sh.trip_id
    JOIN stops_with_city s ON s.stop_id  = st.stop_id
    WHERE s.city IN ('נצרת', 'ירושלים', 'חיפה', 'קרית ביאליק', 'עמק יזרעאל', 'מטה בנימין')
)
SELECT
    c.city,
    a.agency_name,
    COUNT(DISTINCT c.route_id) AS routes,
    COUNT(*)                   AS shabbat_trips
FROM city_shabbat c
JOIN routes r ON r.route_id  = c.route_id
JOIN agency a ON a.agency_id = r.agency_id
GROUP BY c.city, a.agency_name
ORDER BY c.city, shabbat_trips DESC;