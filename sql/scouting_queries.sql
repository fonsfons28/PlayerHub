-- 1. Top 10 Goal Contributors (2021 Season)
-- Combines goals and assists for every player across all 2021 matches.
SELECT
    p.player_name,
    c.club_name,
    p.position,
    SUM(a.goals) AS goals,
    SUM(a.assists) AS assists,
    SUM(a.goals + a.assists) AS goal_contributions,
    SUM(a.minutes_played) AS minutes_played
FROM appearances a
JOIN games g ON a.game_id = g.game_id
JOIN players p ON a.player_id = p.player_id
LEFT JOIN clubs c ON p.current_club_id = c.club_id
WHERE g.season = 2021
GROUP BY p.player_id
ORDER BY goal_contributions DESC
LIMIT 10;


-- 2. Most Efficient Players: Goals + Assists per 90 Minutes (2021 Season)
-- Uses 90.0 (decimal) so SQLite does float division, and HAVING filters out small sample sizes.
SELECT
    p.player_name,
    c.club_name,
    p.position,
    SUM(a.goals) AS goals,
    SUM(a.assists) AS assists,
    SUM(a.minutes_played) AS minutes_played,
    ROUND((SUM(a.goals + a.assists) * 90.0) / SUM(a.minutes_played), 2) AS ga_per_90
FROM appearances a
JOIN games g ON a.game_id = g.game_id
JOIN players p ON a.player_id = p.player_id
LEFT JOIN clubs c ON p.current_club_id = c.club_id
WHERE g.season = 2021
GROUP BY p.player_id
HAVING SUM(a.minutes_played) >= 900
ORDER BY ga_per_90 DESC
LIMIT 10;


-- 3. Undervalued "Moneyball" Targets (2021 Top-Flight Leagues, <= £10M)
-- Finds high-output players in first-tier leagues whose market value is £10M or less.
SELECT
    p.player_name,
    c.club_name,
    comp.name AS league,
    p.position,
    ROUND(p.market_value_in_gbp / 1000000.0, 2) AS market_value_gbp_m,
    SUM(a.goals) AS goals,
    SUM(a.assists) AS assists,
    SUM(a.minutes_played) AS minutes_played,
    ROUND((SUM(a.goals + a.assists) * 90.0) / SUM(a.minutes_played), 2) AS ga_per_90
FROM appearances a
JOIN games g ON a.game_id = g.game_id
JOIN competitions comp ON g.competition_id = comp.competition_id
JOIN players p ON a.player_id = p.player_id
LEFT JOIN clubs c ON p.current_club_id = c.club_id
WHERE g.season = 2021
  AND comp.type = 'first_tier'
  AND p.market_value_in_gbp IS NOT NULL
  AND p.market_value_in_gbp <= 10000000
GROUP BY p.player_id, comp.competition_id
HAVING SUM(a.minutes_played) >= 900
ORDER BY ga_per_90 DESC
LIMIT 10;


-- 4. Top Young Prospects (Born 2000 or Later, 2021 Season)
-- Filters by date of birth to spotlight breakout young players with regular playing time.
SELECT
    p.player_name,
    p.date_of_birth,
    c.club_name,
    p.position,
    ROUND(p.market_value_in_gbp / 1000000.0, 2) AS market_value_gbp_m,
    SUM(a.goals) AS goals,
    SUM(a.assists) AS assists,
    SUM(a.minutes_played) AS minutes_played,
    ROUND((SUM(a.goals + a.assists) * 90.0) / SUM(a.minutes_played), 2) AS ga_per_90
FROM appearances a
JOIN games g ON a.game_id = g.game_id
JOIN players p ON a.player_id = p.player_id
LEFT JOIN clubs c ON p.current_club_id = c.club_id
WHERE g.season = 2021
  AND p.date_of_birth >= '2000-01-01'
GROUP BY p.player_id
HAVING SUM(a.minutes_played) >= 900
ORDER BY ga_per_90 DESC
LIMIT 10;


-- 5. #1 Goal Contributor in Each Top-Tier League (2021 Season)
-- Uses a CTE (WITH) to total stats per league, then RANK() to pick #1 in each league.
WITH league_stats AS (
    SELECT
        comp.name AS league,
        p.player_name,
        c.club_name,
        SUM(a.goals) AS goals,
        SUM(a.assists) AS assists,
        SUM(a.goals + a.assists) AS goal_contributions
    FROM appearances a
    JOIN games g ON a.game_id = g.game_id
    JOIN competitions comp ON g.competition_id = comp.competition_id
    JOIN players p ON a.player_id = p.player_id
    LEFT JOIN clubs c ON p.current_club_id = c.club_id
    WHERE g.season = 2021
      AND comp.type = 'first_tier'
    GROUP BY comp.competition_id, p.player_id
),
ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY league ORDER BY goal_contributions DESC) AS league_rank
    FROM league_stats
)
SELECT
    league,
    player_name,
    club_name,
    goals,
    assists,
    goal_contributions
FROM ranked
WHERE league_rank = 1
ORDER BY goal_contributions DESC;
