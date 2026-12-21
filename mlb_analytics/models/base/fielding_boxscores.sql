WITH sides AS (
  SELECT
    game_pk,
    game_date,
    fetched_at,
    'away'                                AS side,
    JSON_EXTRACT(payload, '$.teams.away') AS team
  FROM {{ source('raw', 'boxscore') }}

  UNION ALL

  SELECT
    game_pk,
    game_date,
    fetched_at,
    'home'                                AS side,
    JSON_EXTRACT(payload, '$.teams.home') AS team
  FROM {{ source('raw', 'boxscore') }}
),

players AS (
  SELECT
    s.game_pk,
    s.game_date,
    s.fetched_at,
    s.side,
    s.team,
    p.value AS player
  FROM sides AS s,
    JSON_EACH(s.team, '$.players') AS p
)

SELECT
  game_pk,
  game_date,
  side,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.person.id') AS INTEGER) AS player_id,
  JSON_EXTRACT_STRING(player, '$.person.fullName') AS player_name,
  JSON_EXTRACT_STRING(player, '$.position.name') AS player_position,
  JSON_EXTRACT_STRING(player, '$.position.abbreviation') AS player_position_abbreviation,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.gamesStarted') AS INTEGER) AS games_started,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.caughtStealing') AS INTEGER) AS caught_stealing,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.stolenBases') AS INTEGER) AS stolen_bases,
  CASE WHEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.stolenBasePercentage') AS DECIMAL(15, 3)) IS NOT NULL THEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.stolenBasePercentage') AS DECIMAL(15, 3)) ELSE 0.000 END AS stolen_base_percentage,
  CASE WHEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.caughtStealingPercentage') AS DECIMAL(15, 3)) IS NOT NULL THEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.caughtStealingPercentage') AS DECIMAL(15, 3)) ELSE 0.000 END AS caught_stealing_percentage,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.assists') AS INTEGER) AS assists,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.putOuts') AS INTEGER) AS put_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.errors') AS INTEGER) AS errors,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.chances') AS INTEGER) AS chances,
  CASE WHEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.fielding') AS DECIMAL(15, 3)) IS NOT NULL THEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.fielding') AS DECIMAL(15, 3)) ELSE 0.000 END AS fielding_percentage,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.passedBall') AS INTEGER) AS passed_balls,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.fielding.pickoffs') AS INTEGER) AS pickoffs,
  fetched_at
FROM players
WHERE
  player_id IS NOT NULL
  AND LEN(JSON_KEYS(player, '$.stats.fielding')) > 0
  AND (
    COALESCE(games_started, 0)
    + COALESCE(caught_stealing, 0)
    + COALESCE(assists, 0)
    + COALESCE(put_outs, 0)
    + COALESCE(errors, 0)
    + COALESCE(chances, 0)
    + COALESCE(passed_balls, 0)
    + COALESCE(pickoffs, 0)
  ) > 0
ORDER BY game_date, game_pk, side DESC, player_id