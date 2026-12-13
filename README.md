# Israel's Public Transport: When and Where Does It Run?

SQL analysis of the official schedules of every bus, train and light rail line in Israel (Ministry of Transport GTFS feed), using **DuckDB**, with an interactive **Tableau Public** dashboard.

**[▶ View the interactive dashboard](https://public.tableau.com/views/IsraelPublicTransportAnalysis/Dashboard1)**

![Dashboard](images/dashboard.png)

---

## Key findings

1. **Public transport almost disappears during Shabbat — but not everywhere.**
   Tel Aviv keeps **0.2%** of its weekday service during Shabbat (44 of 23,397 trips). Nazareth keeps **39.5%**. Shabbat service depends on a city's population and local status quo, not on its size.

2. **Shabbat service comes from entirely different networks.**
   In Jerusalem, **99.6%** of Shabbat trips are run by East Jerusalem operators. In Nazareth, a single local operator (S.A.M) runs **74%**. Haifa is the only major city where mainstream operators (Egged, Superbus) run during Shabbat.

3. **A naive "Saturday" comparison is misleading.**
   Haredi cities first appeared to keep 22–33% of their service on Saturday. Splitting Saturday at 17:00 showed it is almost all *after* Shabbat ends: Bnei Brak has **1** trip during Shabbat and **2,210** after.

4. **Late-night service doesn't follow the "city that never sleeps" stereotype.**
   Jerusalem has **twice** Tel Aviv's late-night trips (846 vs. 428). Haredi cities have the highest share of late-night service (Beitar Illit 5.1%, Modiin Illit 4.9%, vs. 1.8% in Tel Aviv) — the same cities with zero service during Shabbat.
   *Hypothesis tested and rejected:* this is not early-morning commuting — these cities have **0** trips between 04:00 and 05:00.

5. **Counting routes is a misleading measure of service.**
   Israel Railways has 1,064 GTFS "routes" but only ~1 trip per route. Dan has only 261 routes but 240 trips per route, making it the 2nd largest operator by trips.

6. **A weekday has a sharp morning peak and almost no night.**
   ~126,000 trips start on a normal weekday. Service peaks at 07:00 (8,834 trips) and stays high until the evening; only **1.1%** of trips start between 00:00 and 05:00.

---

## Data

- **Source:** [Israel Ministry of Transport GTFS feed](https://gtfs.mot.gov.il/gtfsfiles/israel-public-transportation.zip) (static schedules, downloaded 29 Nov 2026).
- **Size:** 15.5M stop times, 412K trips, 35K stops, 7,730 routes, 36 operators.
- **Reference days:** Wednesday 16 Dec 2026 (weekday) and Saturday 19 Dec 2026, filtered with calendar validity dates.

| Table | Content |
|---|---|
| `agency` | Operators (Egged, Dan, Israel Railways…) |
| `routes` | Routes and their operator |
| `trips` | Scheduled departures of each route |
| `stop_times` | Time of each trip at each stop |
| `stops` | Stops, with name, coordinates and description |
| `calendar` | Days of the week each service runs |

## Methodology and assumptions

- **City of each stop:** extracted from the stop description with a regex (`עיר: (.*?) רציף:`), with **100% coverage**.
- **Trips** are scheduled departures, not passenger counts. Each trip is counted once per city it serves.
- **Shabbat:** Saturday trips starting before 17:00 are counted as *during Shabbat* (Shabbat ends ~17:15–17:30 in mid-December). This cutoff is an assumption.
- **Night:** late night = 00:00–03:59, early morning = 04:00–04:59, measured at each stop. GTFS times above 24:00 (trips after midnight) are normalized with `hour % 24`.

## Data quality issues

- **Malformed source records:** two stops in `stops.txt` (IDs 35135 and 51902, both Jerusalem light rail stations) have their name repeated across several lines with unquoted line breaks. They cannot be parsed as valid CSV, so they are skipped and logged with DuckDB's `store_rejects` (2 of 35,414 stops).
- **GTFS "routes" ≠ lines:** each route variant counts as a separate route, so route counts overstate operators such as Israel Railways.

## Repository structure

```
├── sql/
│   ├── 00_load_data.sql          # Load GTFS into DuckDB, log malformed rows
│   ├── 01_data_exploration.sql   # Operators: routes vs. trips
│   ├── 02_shabbat_service.sql    # Shabbat service by city and operator
│   └── 03_service_by_hour.sql    # Service by hour, late-night service by city
├── data/processed/               # Query results used by the dashboard
└── images/                       # Dashboard screenshot
```

## How to reproduce

Requires [DuckDB](https://duckdb.org/).

```bash
# 1. Download and unzip the GTFS feed
curl -L -o data/raw/israel-gtfs.zip https://gtfs.mot.gov.il/gtfsfiles/israel-public-transportation.zip
unzip data/raw/israel-gtfs.zip -d data/raw/gtfs

# 2. Load the data
duckdb transit.duckdb < sql/00_load_data.sql

# 3. Run the analyses in order (02 creates a view used by 03)
duckdb transit.duckdb < sql/01_data_exploration.sql
duckdb transit.duckdb < sql/02_shabbat_service.sql
duckdb transit.duckdb < sql/03_service_by_hour.sql
```

Note: the feed covers roughly the next 60 days, so the reference dates in the queries must be updated for a newer download.

## Use of AI

I used Claude (Anthropic) as a tutor throughout this project: it explained concepts, proposed the analysis steps and drafted many of the queries. I ran every query, checked the results against the data and the Israeli context, and decided which findings to keep.

Some AI suggestions were wrong and were corrected by inspecting the data:
- Its first fix for the malformed `stops.txt` (forcing quoted fields) failed; inspecting the raw lines showed the file uses no quotes at all and the real issue was broken records.
- Its hypothesis that Haredi cities' night service was early-morning commuting was **rejected** by the data (0 trips between 04:00 and 05:00).
- It expected trip start times above 24:00; in this feed they appear only at intermediate stops.

## Limitations and next steps

- **Service per resident:** joining population data (Central Bureau of Statistics) to compare service in central vs. peripheral cities.
- **Operator groups:** subsidiaries (e.g. Dan, Dan BaDarom, Dan Be'er Sheva) are counted separately; grouping them by company would change market shares.
- **Planned vs. real service:** this uses schedules only; real-time data (e.g. [Hasadna's Open Bus project](https://github.com/hasadna/open-bus)) would show actual delays and cancellations.
- **English city names** using the feed's `translations.txt`.

## Tools

DuckDB · SQL · Tableau Public · Git/GitHub

---

**Paloma Benguigui** · B.Sc. Technology Management, Bar-Ilan University 