-- 01_data_exploration.sql
-- First look at the data: what routes exist and who operates them.

-- Sample of the routes table
SELECT *
FROM routes
LIMIT 10;

-- Which operators run the most routes?
SELECT
    a.agency_name,
    COUNT(*) AS num_routes
FROM routes r
JOIN agency a ON r.agency_id = a.agency_id
GROUP BY a.agency_name
ORDER BY num_routes DESC;


-- Routes count is misleading (e.g. Israel Railways has 1,064 GTFS "routes"),
-- so service volume is measured by number of scheduled trips instead.
SELECT
    a.agency_name,
    COUNT(DISTINCT r.route_id)                           AS num_routes,
    COUNT(t.trip_id)                                     AS num_trips,
    ROUND(COUNT(t.trip_id) / COUNT(DISTINCT r.route_id)) AS trips_per_route
FROM trips t
JOIN routes r ON t.route_id  = r.route_id
JOIN agency a ON r.agency_id = a.agency_id
GROUP BY a.agency_name
ORDER BY num_trips DESC;