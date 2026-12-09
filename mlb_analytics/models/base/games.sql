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
    json_extract_string(game, '$.season') AS season,
    fetched_at
FROM unnest_source_data