WITH unnest_source_data AS (
  SELECT
    game_date,
    fetched_at,
    game
  FROM (
    SELECT
      game_date,
      fetched_at,
      UNNEST(CAST(JSON_EXTRACT(payload, '$.dates[0].games') AS JSON[])) AS game
    FROM {{ source('raw', 'schedule') }}
  )
  ORDER BY game_date
)

SELECT
  game_date,
  JSON_EXTRACT_STRING(game, '$.gamePk')                   AS game_pk,
  JSON_EXTRACT_STRING(game, '$.gameGuid')                 AS game_guid,
  JSON_EXTRACT_STRING(game, '$.gameType')                 AS game_type,
  JSON_EXTRACT_STRING(game, '$.status.abstractGameState') AS abstract_game_state,
  JSON_EXTRACT_STRING(game, '$.status.detailedState')     AS detailed_game_state,
  JSON_EXTRACT_STRING(game, '$.season')                   AS season,
  JSON_EXTRACT_STRING(game, '$.teams.away.team.id')       AS away_team_id,
  JSON_EXTRACT_STRING(game, '$.teams.away.team.name')     AS away_team_name,
  JSON_EXTRACT_STRING(game, '$.teams.away.score')         AS away_team_score,
  JSON_EXTRACT_STRING(game, '$.teams.away.isWinner')      AS away_team_is_winner,
  JSON_EXTRACT_STRING(game, '$.teams.home.team.id')       AS home_team_id,
  JSON_EXTRACT_STRING(game, '$.teams.home.team.name')     AS home_team_name,
  JSON_EXTRACT_STRING(game, '$.teams.home.score')         AS home_team_score,
  JSON_EXTRACT_STRING(game, '$.teams.home.isWinner')      AS home_team_is_winner,
  JSON_EXTRACT_STRING(game, '$.venue.id')                 AS venue_id,
  JSON_EXTRACT_STRING(game, '$.venue.name')               AS venue_name,
  JSON_EXTRACT_STRING(game, '$.doubleHeader')             AS double_header,
  JSON_EXTRACT_STRING(game, '$.gamedayType')              AS gameday_type,
  JSON_EXTRACT_STRING(game, '$.dayNight')                 AS day_night,
  JSON_EXTRACT_STRING(game, '$.scheduledInnings')         AS scheduled_innings,
  JSON_EXTRACT_STRING(game, '$.gamesInSeries')            AS games_in_series,
  JSON_EXTRACT_STRING(game, '$.seriesGameNumber')         AS series_game_number,
  JSON_EXTRACT_STRING(game, '$.seriesDescription')        AS series_description,
  JSON_EXTRACT_STRING(game, '$.ifNecessaryDescription')   AS misc_description,
  fetched_at
FROM unnest_source_data