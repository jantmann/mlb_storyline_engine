WITH unnest_source_data AS (
    SELECT game_date, fetched_at, game
    FROM (
        SELECT game_date, fetched_at,
               unnest(CAST(json_extract(payload, '$.dates[0].games') AS JSON[])) AS game
        FROM {{ source('raw', 'schedule') }}
    )
    ORDER BY game_date
)

SELECT 
    game_date,
    json_extract_string(game, '$.gamePk') AS game_pk,
    json_extract_string(game, '$.gameGuid') AS game_guid,
    json_extract_string(game, '$.gameType') AS game_type,
    json_extract_string(game, '$.status.abstractGameState') AS abstract_game_state,
    json_extract_string(game, '$.status.detailedState') AS detailed_game_state,
    json_extract_string(game, '$.season') AS season,
    json_extract_string(game, '$.teams.away.team.id') AS away_team_id,
    json_extract_string(game, '$.teams.away.team.name') AS away_team_name,
    json_extract_string(game, '$.teams.away.score') AS away_team_score,
    json_extract_string(game, '$.teams.away.isWinner') AS away_team_is_winner,
    json_extract_string(game, '$.teams.home.team.id') AS home_team_id,
    json_extract_string(game, '$.teams.home.team.name') AS home_team_name,
    json_extract_string(game, '$.teams.home.score') AS home_team_score,
    json_extract_string(game, '$.teams.home.isWinner') AS home_team_is_winner,
    json_extract_string(game, '$.venue.id') AS venue_id,
    json_extract_string(game, '$.venue.name') AS venue_name,
    json_extract_string(game, '$.doubleHeader') AS double_header,
    json_extract_string(game, '$.gamedayType') AS gameday_type,
    json_extract_string(game, '$.dayNight') AS day_night,
    json_extract_string(game, '$.scheduledInnings') AS scheduled_innings,
    json_extract_string(game, '$.gamesInSeries') AS games_in_series,
    json_extract_string(game, '$.seriesGameNumber') AS series_game_number,
    json_extract_string(game, '$.seriesDescription') AS series_description,
    json_extract_string(game, '$.ifNecessaryDescription') AS misc_description,
    fetched_at
FROM unnest_source_data