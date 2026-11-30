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