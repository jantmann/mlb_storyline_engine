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
)

SELECT
  game_pk,
  game_date,
  side,
  TRY_CAST(JSON_EXTRACT_STRING(team, '$.team.id') AS INTEGER)                      AS team_id,
  JSON_EXTRACT_STRING(team, '$.team.name')                                         AS team_name,
  TRY_CAST(JSON_EXTRACT_STRING(team, '$.teamStats.batting.runs') AS INTEGER)       AS runs,
  TRY_CAST(JSON_EXTRACT_STRING(team, '$.teamStats.batting.hits') AS INTEGER)       AS hits,
  TRY_CAST(JSON_EXTRACT_STRING(team, '$.teamStats.batting.homeRuns') AS INTEGER)   AS home_runs,
  TRY_CAST(JSON_EXTRACT_STRING(team, '$.teamStats.batting.leftOnBase') AS INTEGER) AS left_on_base,
  TRY_CAST(JSON_EXTRACT_STRING(team, '$.teamStats.fielding.errors') AS INTEGER)    AS errors,
  fetched_at
FROM sides