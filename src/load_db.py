from pathlib import Path
import sqlite3
import pandas as pd

RAW_DIR = Path("data/raw")
DB_PATH = Path("data/processed/playerhub.db")
SCHEMA_PATH = Path("sql/schema.sql")


def init_db(db_path: Path, schema_path: Path) -> sqlite3.Connection:
    # Make sure the output folder exists, and remove any old database so we start fresh
    db_path.parent.mkdir(parents=True, exist_ok=True)
    if db_path.exists():
        db_path.unlink()

    conn = sqlite3.connect(db_path)
    conn.execute("PRAGMA foreign_keys = ON;")

    # Build the empty tables defined in schema.sql
    schema_sql = schema_path.read_text(encoding="utf-8")
    conn.executescript(schema_sql)
    return conn


def load_competitions(conn: sqlite3.Connection) -> set:
    cols = ["competition_id", "name", "type", "country_name", "confederation"]
    df = pd.read_csv(RAW_DIR / "competitions.csv")[cols]
    df = df.dropna(subset=["competition_id", "name"]).drop_duplicates(subset=["competition_id"])

    df.to_sql("competitions", conn, if_exists="append", index=False)
    return set(df["competition_id"])


def load_clubs(conn: sqlite3.Connection, valid_competitions: set) -> set:
    df = pd.read_csv(RAW_DIR / "clubs.csv")

    # Use pretty_name as club_name, falling back to name if pretty_name is blank
    df["club_name"] = df["pretty_name"].fillna(df["name"])

    cols = [
        "club_id",
        "club_name",
        "domestic_competition_id",
        "total_market_value",
        "squad_size",
        "average_age",
        "stadium_name",
        "coach_name",
    ]
    df = df[cols].dropna(subset=["club_id", "club_name"]).drop_duplicates(subset=["club_id"])

    # Clear competition IDs that don't exist in the competitions table
    df.loc[~df["domestic_competition_id"].isin(valid_competitions), "domestic_competition_id"] = None

    df.to_sql("clubs", conn, if_exists="append", index=False)
    return set(df["club_id"])


def load_players(conn: sqlite3.Connection, valid_clubs: set) -> set:
    df = pd.read_csv(RAW_DIR / "players.csv")

    # Use pretty_name as player_name, falling back to name if pretty_name is blank
    df["player_name"] = df["pretty_name"].fillna(df["name"])

    cols = [
        "player_id",
        "player_name",
        "current_club_id",
        "country_of_citizenship",
        "date_of_birth",
        "position",
        "sub_position",
        "foot",
        "height_in_cm",
        "market_value_in_gbp",
        "highest_market_value_in_gbp",
        "last_season",
    ]
    df = df[cols].dropna(subset=["player_id", "player_name"]).drop_duplicates(subset=["player_id"])

    # Clear club IDs that don't exist in the clubs table
    df.loc[~df["current_club_id"].isin(valid_clubs), "current_club_id"] = None

    df.to_sql("players", conn, if_exists="append", index=False)
    return set(df["player_id"])


def load_games(
    conn: sqlite3.Connection, valid_competitions: set, valid_clubs: set
) -> set:
    df = pd.read_csv(RAW_DIR / "games.csv")

    # Match column names to schema.sql
    df = df.rename(columns={"competition_code": "competition_id", "date": "game_date"})

    cols = [
        "game_id",
        "competition_id",
        "season",
        "round",
        "game_date",
        "home_club_id",
        "away_club_id",
        "home_club_goals",
        "away_club_goals",
        "stadium",
        "attendance",
    ]
    df = df[cols].dropna(subset=["game_id"]).drop_duplicates(subset=["game_id"])

    # Clear any IDs that don't exist in the parent tables
    df.loc[~df["competition_id"].isin(valid_competitions), "competition_id"] = None
    df.loc[~df["home_club_id"].isin(valid_clubs), "home_club_id"] = None
    df.loc[~df["away_club_id"].isin(valid_clubs), "away_club_id"] = None

    df.to_sql("games", conn, if_exists="append", index=False)
    return set(df["game_id"])


def load_appearances(
    conn: sqlite3.Connection,
    valid_games: set,
    valid_players: set,
    valid_clubs: set,
    valid_competitions: set,
) -> None:
    cols = [
        "appearance_id",
        "game_id",
        "player_id",
        "player_club_id",
        "competition_id",
        "goals",
        "assists",
        "minutes_played",
        "yellow_cards",
        "red_cards",
    ]
    df = pd.read_csv(RAW_DIR / "appearances.csv")[cols]
    df = df.dropna(subset=["appearance_id", "game_id", "player_id"]).drop_duplicates(subset=["appearance_id"])

    # Keep only rows that point to a valid game and player
    df = df[df["game_id"].isin(valid_games) & df["player_id"].isin(valid_players)]

    # Clear optional club/competition IDs if they don't exist in parent tables
    df.loc[~df["player_club_id"].isin(valid_clubs), "player_club_id"] = None
    df.loc[~df["competition_id"].isin(valid_competitions), "competition_id"] = None

    # Insert in chunks since appearances.csv has over 1 million rows
    df.to_sql("appearances", conn, if_exists="append", index=False, chunksize=10_000)


def verify_db(conn: sqlite3.Connection) -> None:
    tables = ["competitions", "clubs", "players", "games", "appearances"]
    print("\nDatabase row counts:")
    for table in tables:
        count = conn.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        print(f"  {table}: {count:,}")


def main() -> None:
    conn = init_db(DB_PATH, SCHEMA_PATH)
    try:
        # Load parent tables first so foreign keys stay valid
        valid_competitions = load_competitions(conn)
        valid_clubs = load_clubs(conn, valid_competitions)
        valid_players = load_players(conn, valid_clubs)
        valid_games = load_games(conn, valid_competitions, valid_clubs)
        load_appearances(
            conn, valid_games, valid_players, valid_clubs, valid_competitions
        )
        conn.commit()
        verify_db(conn)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
