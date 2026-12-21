-- =====================================================================
-- ASSET REFRESH — SOURCE VIEWS (run once in a SQL editor / notebook)
-- Map your real tables to two clean views. Everything else reads these.
-- Replace:  asset_mgmt.refresh       -> your catalog.schema
--           <your_plan_table>        -> weekly refresh plan
--           <your_orders_table>      -> one row per replacement device
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS asset_mgmt.refresh;

-- Weekly plan: one row per week per region / device type / wave.
-- week_start must be the MONDAY of the week.
CREATE OR REPLACE VIEW asset_mgmt.refresh.v_refresh_plan AS
SELECT
  CAST(date_trunc('WEEK', week_start) AS DATE) AS week_start,   -- forces Monday
  region,
  device_type,
  wave,
  CAST(planned_qty AS INT)                     AS planned_qty
FROM <your_plan_table>;

-- Orders / devices: one row per replacement device.
-- return_date = date the OLD device was received back.
CREATE OR REPLACE VIEW asset_mgmt.refresh.v_refresh_orders AS
SELECT
  order_id,
  asset_id,
  region,
  device_type,
  wave,
  CAST(ship_date       AS DATE) AS ship_date,
  CAST(activation_date AS DATE) AS activation_date,
  CAST(return_date     AS DATE) AS return_date
FROM <your_orders_table>;

-- If region lives in a location dimension instead, join it here, e.g.:
--   FROM <your_orders_table> o
--   LEFT JOIN <your_location_dim> l ON o.location_key = l.location_key
