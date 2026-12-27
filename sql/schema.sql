-- Enable Foreign Key enforcement in SQLite
PRAGMA foreign_keys = ON;

-- 1. Competitions (Parent Table)
CREATE TABLE IF NOT EXISTS competitions (
    competition_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT,
    country_name TEXT,
    confederation TEXT
);

-- 2. Clubs (Links to Competitions)
CREATE TABLE IF NOT EXISTS clubs (
    club_id INTEGER PRIMARY KEY,
    club_name TEXT NOT NULL,
    domestic_competition_id TEXT,
    total_market_value REAL,
    squad_size INTEGER,
    average_age REAL,
    stadium_name TEXT,
    coach_name TEXT,
    FOREIGN KEY (domestic_competition_id) REFERENCES competitions(competition_id)
);

-- 3. Players (Links to Clubs)
CREATE TABLE IF NOT EXISTS players (
    player_id INTEGER PRIMARY KEY,
    player_name TEXT NOT NULL,
    current_club_id INTEGER,
    country_of_citizenship TEXT,
    date_of_birth TEXT,
    position TEXT,
    sub_position TEXT,
    foot TEXT,
    height_in_cm INTEGER,
    market_value_in_gbp REAL,
    highest_market_value_in_gbp REAL,
    last_season INTEGER,
    FOREIGN KEY (current_club_id) REFERENCES clubs(club_id)
);

-- 4. Games / Matches (Links to Competitions & Clubs)
CREATE TABLE IF NOT EXISTS games (
    game_id INTEGER PRIMARY KEY,
    competition_id TEXT,
    season INTEGER,
    round TEXT,
    game_date TEXT,
    home_club_id INTEGER,
    away_club_id INTEGER,
    home_club_goals INTEGER,
    away_club_goals INTEGER,
    stadium TEXT,
    attendance INTEGER,
    FOREIGN KEY (competition_id) REFERENCES competitions(competition_id),
    FOREIGN KEY (home_club_id) REFERENCES clubs(club_id),
    FOREIGN KEY (away_club_id) REFERENCES clubs(club_id)
);

-- 5. Appearances / Match-Level Player Stats (Child Table)
CREATE TABLE IF NOT EXISTS appearances (
    appearance_id TEXT PRIMARY KEY,
    game_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    player_club_id INTEGER,
    competition_id TEXT,
    goals INTEGER DEFAULT 0,
    assists INTEGER DEFAULT 0,
    minutes_played INTEGER DEFAULT 0,
    yellow_cards INTEGER DEFAULT 0,
    red_cards INTEGER DEFAULT 0,
    FOREIGN KEY (game_id) REFERENCES games(game_id),
    FOREIGN KEY (player_id) REFERENCES players(player_id),
    FOREIGN KEY (player_club_id) REFERENCES clubs(club_id),
    FOREIGN KEY (competition_id) REFERENCES competitions(competition_id)
);