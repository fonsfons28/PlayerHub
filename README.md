# PlayerHub

A football (soccer) player scouting database and SQL analytics pipeline built with **Python**, **pandas**, and **SQLite**.

PlayerHub takes raw Transfermarkt-style CSV datasets (over 1 million match appearance records), cleans and validates them with a Python ETL pipeline, loads them into a normalized relational SQLite database, and runs SQL scouting queries to surface top performers, per-90 efficiency leaders, undervalued transfer targets, and young prospects.

---

## Project Structure

```text
PlayerHub/
├── data/
│   ├── raw/                  # Raw CSV datasets (ignored in git)
│   └── processed/            # Generated SQLite database: playerhub.db (ignored in git)
├── sql/
│   ├── schema.sql            # Normalized 5-table SQLite schema with foreign keys
│   └── scouting_queries.sql  # Scouting & analytics SQL queries
├── src/
│   ├── inspect_data.py       # Profiles raw CSV shapes, columns, and missing values
│   └── load_db.py            # ETL script that cleans CSVs and populates playerhub.db
└── requirements.txt
```

---

## Database Schema

`sql/schema.sql` defines 5 normalized tables with `PRAGMA foreign_keys = ON`:

| Table | Description | Loaded Rows |
|---|---|---:|
| `competitions` | Domestic leagues and cup competitions | 42 |
| `clubs` | Club profiles, squad size, stadium, and valuation | 400 |
| `players` | Player demographics, position, foot, height, and market value | 23,711 |
| `games` | Match metadata, season, scores, and attendance (2011–2021) | 56,100 |
| `appearances` | Match-level player stats (goals, assists, minutes, cards) | 1,038,688 |

---

## Getting Started

1. **Create and activate a virtual environment**
   ```powershell
   python -m venv .venv
   .venv\Scripts\Activate.ps1
   pip install -r requirements.txt
   ```

2. **Add the raw CSV files** into `data/raw/` (`competitions.csv`, `clubs.csv`, `players.csv`, `games.csv`, `appearances.csv`).

3. **Inspect the raw datasets**
   ```powershell
   python src/inspect_data.py
   ```

4. **Build the SQLite database**
   ```powershell
   python src/load_db.py
   ```
   This creates `data/processed/playerhub.db`, enforces foreign keys, filters orphan records, and prints row counts for every table.

5. **Run the scouting queries**
   Open `data/processed/playerhub.db` in any SQLite client (or VS Code SQLite extension) and run the queries in `sql/scouting_queries.sql`.

---

## Scouting Queries & Sample Insights (2021 Season)

`sql/scouting_queries.sql` includes 5 queries demonstrating joins, aggregations, per-90 rate normalization, `HAVING` filters, CTEs (`WITH`), and window functions (`RANK() OVER`):

1. **Top Goal Contributors:** Kylian Mbappé (59 G+A), Karim Benzema (59), Robert Lewandowski (57)
2. **Most Efficient (G+A per 90 mins, min. 900 mins):** Kylian Mbappé (1.43), Erling Haaland (1.39), Karim Benzema (1.35)
3. **Undervalued "Moneyball" Targets (Top-Tier Leagues, <= £10M):** Jackson Muleka (£4.5M, 1.44 G+A/90), Shamar Nicholson (£6.75M, 1.24), Artem Dovbyk (£4.5M, 1.15)
4. **Top Young Prospects (Born 2000+):** Erling Haaland (1.39 G+A/90), Fábio Vieira (1.14), Mohamed Daramy (1.12)
5. **#1 Goal Contributor per Top-Tier League:** Mbappé (Ligue 1), Lewandowski (Bundesliga), Benzema (LaLiga), Mohamed Salah (Premier League), Deniz Undav (Jupiler Pro League)

---

## Tech Stack

- **Python** (`pandas`, `sqlite3`, `pathlib`)
- **SQLite** (relational schema, foreign key constraints, CTEs, window functions)
