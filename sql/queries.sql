-- =====================================================================
-- DBA Mini-Project - REWATER - queries.sql
-- Q1-Q5 are also written in relational algebra in the report (Ch. 4).
-- Q6-Q10: outer join, GROUP BY / HAVING, subqueries (Ch. 5).
-- =====================================================================

-- Q1. Which sites are active, and which client owns each one?
SELECT s.name AS site_name, s.city, c.name AS client_name
FROM site s
JOIN client c ON c.client_id = s.client_id
WHERE s.is_active;

-- Q2. Which critical alerts are not cleared yet, and on which site?
SELECT a.alert_id, a.alert_type, a.raised_at, s.name AS site_name
FROM alert a
JOIN site s ON s.site_id = a.site_id
WHERE a.severity = 'Critical' AND a.status <> 'Cleared';

-- Q3. Which lab samples have a turbidity above 5 NTU?
SELECT r.sample_code, ls.collection_date, r.result_value
FROM lab_result r
JOIN lab_sample ls ON ls.sample_code = r.sample_code
WHERE r.param_code = 'TURB' AND r.result_value > 5;

-- Q4. Which sites have never produced a batch? (difference)
SELECT site_id FROM site
EXCEPT
SELECT f.site_id FROM filter f JOIN batch b ON b.filter_id = f.filter_id
ORDER BY site_id;

-- Q5. Which devices received both a STOP and a RESUME command? (intersection)
SELECT device_id FROM device_command WHERE command_type = 'STOP'
INTERSECT
SELECT device_id FROM device_command WHERE command_type = 'RESUME'
ORDER BY device_id;

-- Q6. How many alerts does each site have, including sites with none? (outer join)
SELECT s.site_id, s.name, COUNT(a.alert_id) AS alert_count
FROM site s
LEFT JOIN alert a ON a.site_id = s.site_id
GROUP BY s.site_id, s.name
ORDER BY alert_count DESC, s.site_id;

-- Q7. Which sites have produced more than 150 litres of completed water? (GROUP BY / HAVING)
SELECT f.site_id, COUNT(*) AS batch_count, SUM(b.volume_l) AS total_litres
FROM batch b
JOIN filter f ON f.filter_id = b.filter_id
WHERE b.status = 'Completed'
GROUP BY f.site_id
HAVING SUM(b.volume_l) > 150
ORDER BY f.site_id;

-- Q8. Which batches have a mean turbidity above the mean of all readings? (subquery)
SELECT r.batch_id, ROUND(AVG(r.reading_value), 2) AS avg_turbidity
FROM sensor_reading r
JOIN sensor s ON s.sensor_id = r.sensor_id
WHERE s.parameter = 'turbidity'
GROUP BY r.batch_id
HAVING AVG(r.reading_value) > (
    SELECT AVG(r2.reading_value)
    FROM sensor_reading r2
    JOIN sensor s2 ON s2.sensor_id = r2.sensor_id
    WHERE s2.parameter = 'turbidity')
ORDER BY r.batch_id;

-- Q9. Which quality parameters have never been measured? (NOT EXISTS)
SELECT p.param_code, p.name
FROM quality_parameter p
WHERE NOT EXISTS (SELECT 1 FROM lab_result r WHERE r.param_code = p.param_code);

-- Q10. Which lab results, not replaced by a correction, break a bathing limit?
SELECT r.sample_code, r.param_code, r.result_value, l.min_value, l.max_value
FROM lab_result r
JOIN lab_sample ls ON ls.sample_code = r.sample_code
JOIN quality_limit l ON l.param_code = r.param_code
    AND l.intended_use = 'Bathing'
    AND ls.collection_date >= l.effective_from
    AND (l.effective_to IS NULL OR ls.collection_date <= l.effective_to)
WHERE (r.result_value > l.max_value OR r.result_value < l.min_value)
  AND r.result_id NOT IN (SELECT original_result_id FROM supersedes)
ORDER BY r.sample_code;

-- =====================================================================
-- Transaction (Ch. 3): replace the filter of site 3.
-- Retiring the old filter, adding the new one and its media must be
-- all or nothing: the site must never be left without an active filter.
-- =====================================================================
BEGIN;

-- Retire the old filter (its batches stay linked to it)
UPDATE filter SET status = 'Retired', retired_on = DATE '2026-12-24'
WHERE filter_id = 3;

-- Retire the media of the old filter
UPDATE filter_media SET replaced_on = DATE '2026-12-24'
WHERE filter_id = 3 AND replaced_on IS NULL;

-- Register the new filter
INSERT INTO filter (filter_id, filter_type, installed_on, status, site_id)
VALUES (14, 'Activated carbon', DATE '2026-12-24', 'Active', 3);

-- Register its media
INSERT INTO filter_media (media_id, media_type, installed_on, media_condition, filter_id)
VALUES (14, 'Carbon', DATE '2026-12-24', 'Good', 14);

COMMIT;
