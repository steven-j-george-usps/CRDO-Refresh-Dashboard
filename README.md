# Asset Refresh: Databricks AI/BI Dashboard (Vega-Lite)

The same exec page as the Power BI version, rebuilt as a native AI/BI dashboard. It has:
- a completion-rate ring
- Shipped / Activated / Returned pipeline cards
- a weekly planned vs actual chart
- a progress-by-region table

All four visuals are **Custom Viz** widgets driven by Vega-Lite (Public Preview), fed by two SQL datasets.

```
sql/00_source_views.sql            map your tables -> v_refresh_plan, v_refresh_orders
sql/ds_stage.sql                   dataset 1 (ring, pipeline cards, region table)
sql/ds_weekly.sql                  dataset 2 (weekly chart)
vega/1_completion_ring.vl.json
vega/2_pipeline_cards.vl.json
vega/3_weekly_planned_vs_actual.vl.json
vega/4_region_progress_table.vl.json
preview/dashboard-preview.png      rendered from these exact specs with sample data
```

The SQL was run in Spark against sample data, and every spec was rendered with Vega-Lite 5. What hasn't been tested is the AI/BI editor itself, so check the notes in section 6.

---

## 1. Source views (5 min)
Open `sql/00_source_views.sql` and replace:
- `asset_mgmt.refresh` with your catalog.schema
- `<your_plan_table>` and `<your_orders_table>` with your tables

Then run it. You need `CREATE VIEW` on that schema. Dashboard viewers need `SELECT` on the views, unless you publish with embedded credentials.

Required columns:

| View | Columns |
|---|---|
| `v_refresh_plan` | week_start (any date in the week; cast to Monday), region, device_type, wave, planned_qty |
| `v_refresh_orders` | order_id, asset_id, region, device_type, wave, ship_date, activation_date, return_date |

If you don't use waves, replace `wave` with `'All'` in both views and skip the Wave filter.

## 2. Datasets
Open the dashboard and go to **Data → Create from SQL** twice:
- **ds_stage**: paste `sql/ds_stage.sql` (one row per region, device type, wave and stage)
- **ds_weekly**: paste `sql/ds_weekly.sql` (one row per week, region, device type and wave)

Definitions (same as the Power BI version):
- **Actual / replaced** = activated
- **Completion** = activated to date ÷ total planned
- **Plan to date** = weeks already started, with the current week prorated Mon 20% … Fri 100%
- **Status** = activated ÷ plan to date: ≥98% *On track*, ≥90% *Watch*, otherwise *Behind*
- **Returned** is benchmarked against Activated, not against the plan

`current_date()` uses the warehouse time zone (normally UTC).

## 3. Theme (Settings → Theme → Custom)
Use **light mode**; the specs use fixed light-mode colors.

| Setting | Value |
|---|---|
| Canvas background | `#F5F7FA` |
| Widget background | `#FFFFFF` |
| Widget border | `#E2E8F0` |
| Corner radius | 12 |
| Shadow | On |
| Padding | 16 |
| Title alignment | Left |
| Font | The cleanest sans offered (Inter / Arial) |
| Title font | 15, semibold, `#0F172A` |
| Body / label font | 12–13, `#64748B` |
| Axis / grid line color | `#EEF2F6` |
| Categorical palette | `#2563EB, #0EA5E9, #14B8A6, #8B5CF6, #F59E0B, #64748B` |

## 4. Layout (6-column grid)

| Widget | Type | x | y | w | h (approx.) | Title |
|---|---|---|---|---|---|---|
| Header | Text: `# Asset Refresh Program` plus a one-line subtitle | 0 | 0 | 3 | 2 | – |
| Region | Filter, multiple values | 3 | 0 | 1 | 2 | Region |
| Device type | Filter, multiple values | 4 | 0 | 1 | 2 | Device type |
| Wave | Filter, multiple values | 5 | 0 | 1 | 2 | Wave |
| Completion rate | Custom Viz, `1_completion_ring` | 0 | 2 | 2 | 4 | off |
| Pipeline | Custom Viz, `2_pipeline_cards` | 2 | 2 | 4 | 4 | off |
| Weekly | Custom Viz, `3_weekly_planned_vs_actual` | 0 | 6 | 6 | 8 | Weekly replacements — planned vs actual |
| Region table | Custom Viz, `4_region_progress_table` | 0 | 14 | 6 | 7 | Progress by region |

Size targets: the ring and pipeline widgets need about 140 px of drawing height. The region table needs about 60 px plus 32 px per region.

**Filters.** Bind each filter to **both** datasets: `ds_stage.region` and `ds_weekly.region` (same for device_type and wave). Everything updates together because every spec re-aggregates after filtering.

## 5. Adding each Custom Viz widget
1. Add a visualization widget, choose the dataset, then go to **Advanced → Custom Viz**.
2. In **Fields**, add each column below as a plain column (no SUM or other aggregation). Set its **Name exactly as shown**. The specs reference these names and do their own aggregation.
3. Paste the JSON file into the spec editor.
4. Turn **off** "Turn on default cross-filter". Layered specs don't cross-filter anyway, and it stops a click on the weekly chart from filtering the cards.

| Spec | Dataset | Fields (Name = column) |
|---|---|---|
| 1 Completion ring | ds_stage | region, device_type, wave, stage, count_to_date, planned_total, planned_to_date |
| 2 Pipeline cards | ds_stage | region, device_type, wave, stage, stage_order, count_to_date, count_this_week, planned_total, planned_to_date, activated_td |
| 3 Weekly chart | ds_weekly | week_start, region, device_type, wave, planned, actual, is_future |
| 4 Region table | ds_stage | region, device_type, wave, stage, count_to_date, planned_total, planned_to_date |

> Keep **all** the grain columns (region, device_type, wave, stage / week_start) in Fields. If you drop one, the widget may collapse rows that look identical and undercount.

## 6. If something doesn't render
- **Blank widget.** Open the spec editor's error panel. The most likely cause is a Field Name that doesn't match the JSON exactly (names are case-sensitive).
- **Numbers look doubled.** A Field has SUM applied. Change it back to the plain column.
- **Ring or cards cut off.** Make the widget taller. These two specs position content in pixels from the top, sized for about 140 px or more.
- **Week labels off by one day.** The chart formats dates in UTC on purpose. If your `week_start` arrives as a timestamp in local time, cast it to DATE in `ds_weekly`.
- **Dark mode.** Text is dark on transparent, so it won't read well. Keep the dashboard in light mode, or ask me for a dark-aware version using the `mode` signal.

## 7. Sharing
**Publish** with embedded credentials so execs don't need table access, or with individual credentials if you want Unity Catalog row filters to apply per viewer (for example, region managers see only their region). Turn on **Genie** in dashboard settings so execs can ask follow-up questions such as "which sites in Pacific are behind?".
