-- =====================================================================
-- DATASET: ds_stage
-- Paste into the dashboard's Data tab as a new dataset named ds_stage.
-- Feeds: Completion ring, Pipeline cards, Region progress table.
--
-- Grain: region x device_type x wave x stage (Shipped / Activated / Returned).
-- Every row also carries the plan for its region/device/wave so the
-- Vega-Lite specs can re-aggregate correctly after dashboard filters.
--
-- Definitions
--   as_of_date       today (warehouse time zone, normally UTC)
--   planned_to_date  plan for weeks already started; the current week is
--                    prorated by workdays elapsed (Mon 20% ... Fri 100%)
--   count_to_date    devices that reached this stage on/before as_of_date
--   count_this_week  devices that reached it Monday..as_of_date
-- =====================================================================
WITH params AS (
  SELECT
    current_date()                                   AS as_of,
    CAST(date_trunc('WEEK', current_date()) AS DATE) AS wk_start,           -- Monday
    LEAST((weekday(current_date()) + 1) / 5.0, 1.0)  AS wk_frac             -- weekday(): Mon=0
),

plan AS (
  SELECT
    p.region,
    p.device_type,
    p.wave,
    SUM(p.planned_qty) AS planned_total,
    SUM(CASE
          WHEN p.week_start <  x.wk_start THEN p.planned_qty
          WHEN p.week_start =  x.wk_start THEN p.planned_qty * x.wk_frac
          ELSE 0
        END)           AS planned_to_date
  FROM asset_mgmt.refresh.v_refresh_plan p
  CROSS JOIN params x
  GROUP BY p.region, p.device_type, p.wave
),

orders AS (
  SELECT
    o.region,
    o.device_type,
    o.wave,
    COUNT_IF(o.ship_date       <= x.as_of)                       AS shipped_td,
    COUNT_IF(o.activation_date <= x.as_of)                       AS activated_td,
    COUNT_IF(o.return_date     <= x.as_of)                       AS returned_td,
    COUNT_IF(o.ship_date       BETWEEN x.wk_start AND x.as_of)   AS shipped_wk,
    COUNT_IF(o.activation_date BETWEEN x.wk_start AND x.as_of)   AS activated_wk,
    COUNT_IF(o.return_date     BETWEEN x.wk_start AND x.as_of)   AS returned_wk
  FROM asset_mgmt.refresh.v_refresh_orders o
  CROSS JOIN params x
  GROUP BY o.region, o.device_type, o.wave
),

grain AS (
  SELECT
    COALESCE(p.region,      o.region)      AS region,
    COALESCE(p.device_type, o.device_type) AS device_type,
    COALESCE(p.wave,        o.wave)        AS wave,
    COALESCE(p.planned_total,   0)         AS planned_total,
    COALESCE(p.planned_to_date, 0)         AS planned_to_date,
    COALESCE(o.shipped_td,   0)            AS shipped_td,
    COALESCE(o.activated_td, 0)            AS activated_td,
    COALESCE(o.returned_td,  0)            AS returned_td,
    COALESCE(o.shipped_wk,   0)            AS shipped_wk,
    COALESCE(o.activated_wk, 0)            AS activated_wk,
    COALESCE(o.returned_wk,  0)            AS returned_wk
  FROM plan p
  FULL OUTER JOIN orders o
    ON  p.region      <=> o.region
    AND p.device_type <=> o.device_type
    AND p.wave        <=> o.wave
)

SELECT
  g.region,
  g.device_type,
  g.wave,
  s.stage,
  s.stage_order,
  CASE s.stage
    WHEN 'Shipped'   THEN g.shipped_td
    WHEN 'Activated' THEN g.activated_td
    ELSE                  g.returned_td
  END                                   AS count_to_date,
  CASE s.stage
    WHEN 'Shipped'   THEN g.shipped_wk
    WHEN 'Activated' THEN g.activated_wk
    ELSE                  g.returned_wk
  END                                   AS count_this_week,
  g.planned_total,
  CAST(g.planned_to_date AS DOUBLE)     AS planned_to_date,
  g.activated_td,                                        -- benchmark for Returned
  (SELECT as_of FROM params)            AS as_of_date
FROM grain g
CROSS JOIN (VALUES ('Shipped', 1), ('Activated', 2), ('Returned', 3)) AS s(stage, stage_order)
