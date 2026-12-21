# Asset Refresh: Exec Dashboard Kit for Power BI

A web-app-style Power BI page for an asset refresh program. It has:
- a completion-rate ring card
- three pipeline cards: **Shipped**, **Activated** and **Returned**
- a weekly **planned vs actual** column chart
- a progress-by-region table

| File | What it is |
|---|---|
| `exec-web-theme.json` | Report theme: colors, fonts, card styling, tables, slicers, nav buttons |
| `measures.dax` | Date and Stage tables, all measures, SVG cards, table helpers, header text |
| `canvas-background.png` / `.svg` | Page background (top bar and filter strip) |
| `layout-guide.png` | Exact position and size of every visual |
| `preview-mockup.png` | The target look (sample data) |

## Definitions (change them in `measures.dax` if yours differ)

| Metric | Definition |
|---|---|
| Actual / replaced | New device **activated** |
| Completion rate | Activated to date ÷ total planned (program scope) |
| Plan to date | Planned qty for weeks started; the current week is prorated by workdays (Mon–Fri) |
| Schedule status | Activated ÷ plan to date: ≥98% *On track*, ≥90% *Watch*, otherwise *Behind* |
| Returned benchmark | Compared with **Activated**, not the plan, because returns naturally lag |

---

## 1. Canvas (5 min)
1. **View → Themes → Browse for themes** → `exec-web-theme.json`.
2. **Format page → Canvas settings**: 16:9, 1280 × 720, vertical alignment *Top*.
3. **Canvas background** → `canvas-background.png`, fit **Fit**, transparency 0%.
4. Turn on gridlines and snap to grid with an 8 px grid.

## 2. Model (15 min)
1. Rename `RefreshPlan`, `RefreshOrders` and `Location` in `measures.dax` to your table names.
2. **RefreshPlan** must be one row per week per location, with `WeekStart` = that week's **Monday**. If your plan is keyed by ISO week number, add a Monday date column in Power Query.
3. Relationships:
   - `Date[Date]` → `RefreshPlan[WeekStart]` (active)
   - `Date[Date]` → `RefreshOrders[ShipDate]` (active)
   - `Date[Date]` → `RefreshOrders[ActivationDate]` and `[ReturnDate]` (**inactive**). The measures switch to these with `USERELATIONSHIP`.
4. Create **Date** (then *Mark as date table*, sort `Week` by `WeekStart`) and **Stage** (sort `Stage` by `Order`, no relationships).
5. Paste the measures into a `_Measures` table.
6. Set **Data category = Image URL** on `Completion Card SVG`, `Stage Card SVG`, `Completion Bar SVG` and `Status Pill SVG`.
7. Add the `Refresh Info` Power Query from section 10. `As Of Date` caps at the last refresh, so a future-dated plan never inflates "plan to date".

## 3. Place the visuals

| Slot | Visual | X | Y | W | H |
|---|---|---|---|---|---|
| Title | Text box "Asset Refresh Program", Segoe UI Semibold 15, white | 60 | 14 | 420 | 28 |
| Page tabs | Insert → Buttons → Navigator → **Page navigator** | 856 | 12 | 400 | 32 |
| Slicers ×3 | Dropdown: Region, Device type, Wave | 24 / 216 / 408 | 64 | 180 | 32 |
| Subtitle | Text box: `[Header Subtitle]` / `[Last Refreshed Text]`, right-aligned | 896 | 64 | 360 | 32 |
| Completion rate | Table with `Completion Card SVG` | 24 | 120 | 296 | 120 |
| Shipped / Activated / Returned | Table with `Stage Card SVG` | 336 / 648 / 960 | 120 | 296 | 120 |
| Weekly chart | Clustered column chart | 24 | 256 | 1232 | 248 |
| Region table | Table | 24 | 520 | 1232 | 176 |

### The four cards
1. Add a **Table** visual and drop in the SVG measure.
2. **Pipeline cards only**: visual-level filter `Stage[Stage]` = *Shipped* (then *Activated*, then *Returned* on the other two).
3. Format → **Image size**: H 88, W 264. Column headers off (on older builds, rename the field to a single space). Totals and grid off.
4. Each card reads:
   - **Completion rate**: ring fills to % complete. The black tick on the ring marks where the plan says you should be.
   - **Pipeline cards**: count, "of N planned", and a bar with a black tick at the benchmark. A badge shows "+N this week", and a caption shows points ahead of or behind plan.

### Weekly planned vs actual chart
- X axis: `Date[Week]` (sorted by `WeekStart`), type **Categorical**.
- Y axis: `[Planned]` then `[Actual Replaced]`.
- Colors: Planned **#CBD5E1** (light grey), Actual **#2563EB** (blue). Grey plan behind blue actuals reads instantly. Future weeks show plan only.
- Title / subtitle → fx → `Weekly Chart Title` / `Weekly Chart Subtitle`. The subtitle reads, for example, "Week of Dec 14: 412 of 450 planned (92%) · 2,090 devices remaining".
- Gap between series 2 px, inner padding about 30%, data labels off, Y gridlines on.
- Tooltips: add `[Weekly Attainment %]` and `[Weekly Variance]`.
- Date filtering: filter the visual to the program window (for example a relative date filter, or `Date[WeekStart]` ≥ program start). The chart ignores the slicer-driven *As Of* logic.

**Optional burn-up:** switch the chart to **Line and clustered column** and put `[Cumulative Planned]` and `[Cumulative Actual]` on the secondary axis. This shows whether the program is catching up overall.

**Optional stage toggle:** section 9 shows a field parameter. It lets execs flip the "actual" series between Shipped, Activated and Returned with a button slicer.

### Progress-by-region table
Columns: `Location[Region]`, `[Planned Total]`, `[Shipped to Date]`, `[Activated to Date]`, `[Returned to Date]`, `[Completion Rate]`, `Completion Bar SVG` (rename to "Progress vs plan"), `Status Pill SVG` (rename to "Status").
- Image size H 20, W 140.
- `[Completion Rate]` → Font color → fx → Field value → `Status Color`.
- Sort by `[Schedule Attainment]` ascending so the regions most behind come first. You can add it as a hidden column, or sort by Completion.

## 4. Web-app polish
- Hide the Filter pane for viewers. The filter strip is the filter UI.
- Copy the top bar to every page and **sync the slicers**. Suggested pages: *Overview*, *By region*, *Exceptions* (shipped but not activated more than 7 days, activated but not returned more than 14 days), *Details* (device-level drill-through).
- Add a 320 × 180 **tooltip page** on each card showing the weekly trend for that stage.
- Add alt text to each card ("Completion rate card", and so on), set the tab order, and build the mobile layout with the cards 2 × 2.

## 5. Gotchas
- **SVG blank or broken**: check the data category is *Image URL*. Stage names can't contain `&`, `<` or `'`.
- **Plan to date looks too high**: check that `RefreshPlan[WeekStart]` is a Monday and that `Refresh Info` refreshed.
- **Activated or Returned show the ship-date numbers**: those two relationships must be *inactive*.
- **Theme rejected on an older Desktop build**: delete the `pageNavigator` and `actionButton` blocks.
