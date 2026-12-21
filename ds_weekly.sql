-- =====================================================================
-- DATASET: ds_weekly
-- Paste into the dashboard's Data tab as a new dataset named ds_weekly.
-- Feeds: Weekly replacements — planned vs actual.
--
-- Grain: week_start (Monday) x region x device_type x wave.
-- actual = devices ACTIVATED that week. NULL for future weeks so the
-- chart shows plan only after today.
-- =====================================================================
WITH params AS (
  SELECT current_date() AS as_of
),

plan AS (
  SELECT week_start, region, device_type, wave, SUM(planned_qty) AS planned
  FROM asset_mgmt.refresh.v_refresh_plan
  GROUP BY week_start, region, device_type, wave
),

act AS (
  SELECT
    CAST(date_trunc('WEEK', o.activation_date) AS DATE) AS week_start,
    o.region, o.device_type, o.wave,
    COUNT(*) AS actual
  FROM asset_mgmt.refresh.v_refresh_orders o
  CROSS JOIN params x
  WHERE o.activation_date <= x.as_of
  GROUP BY 1, 2, 3, 4
),

joined AS (
  SELECT
    COALESCE(p.week_start,  a.week_start)  AS week_start,
    COALESCE(p.region,      a.region)      AS region,
    COALESCE(p.device_type, a.device_type) AS device_type,
    COALESCE(p.wave,        a.wave)        AS wave,
    COALESCE(p.planned, 0)                 AS planned,
    a.actual
  FROM plan p
  FULL OUTER JOIN act a
    ON  p.week_start   =   a.week_start
    AND p.region      <=> a.region
    AND p.device_type <=> a.device_type
    AND p.wave        <=> a.wave
)

SELECT
  j.week_start,
  j.region,
  j.device_type,
  j.wave,
  j.planned,
  CASE WHEN j.week_start <= x.as_of THEN COALESCE(j.actual, 0) END AS actual,
  CAST(j.week_start > x.as_of AS INT)                              AS is_future
FROM joined j
CROSS JOIN params x
