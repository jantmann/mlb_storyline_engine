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
  JSON_EXTRACT_STRING(player, '$.stats.batting.summary') AS stats_summary,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.gamesPlayed') AS INTEGER) AS games_played,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.groundOuts') AS INTEGER) AS ground_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.airOuts') AS INTEGER) AS air_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.flyOuts') AS INTEGER) AS fly_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.lineOuts') AS INTEGER) AS line_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.popOuts') AS INTEGER) AS pop_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.runs') AS INTEGER) AS runs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.doubles') AS INTEGER) AS doubles,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.triples') AS INTEGER) AS triples,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.homeRuns') AS INTEGER) AS home_runs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.strikeOuts') AS INTEGER) AS strike_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.baseOnBalls') AS INTEGER) AS walks,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.intentionalWalks') AS INTEGER)   AS intentional_walks,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.hits') AS INTEGER) AS hits,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.hitByPitch') AS INTEGER) AS hit_by_pitch,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.atBats') AS INTEGER) AS at_bats,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.caughtStealing') AS INTEGER) AS caught_stealing,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.stolenBases') AS INTEGER) AS stolen_bases,
  CASE WHEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.stolenBasePercentage') AS DECIMAL(15, 3)) IS NOT NULL THEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.stolenBasePercentage') AS DECIMAL(15, 3)) ELSE 0.000 END AS stolen_base_percentage,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.groundIntoDoublePlay') AS INTEGER) AS gidp,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.groundIntoDoublePlay') AS INTEGER) AS gitp,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.plateAppearances') AS INTEGER) AS plate_appearances,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.totalBases') AS INTEGER) AS total_bases,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.rbi') AS INTEGER) AS rbi,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.leftOnBase') AS INTEGER) AS lob,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.sacBunts') AS INTEGER) AS sac_bunts,  
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.sacFlies') AS INTEGER) AS sac_flies,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.catchersInterference') AS INTEGER) AS catchers_interference,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.pickoffs') AS INTEGER) AS pickoffs,
  CASE WHEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.atBatsPerHomeRun') AS DECIMAL(15, 3)) IS NOT NULL THEN TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.batting.atBatsPerHomeRun') AS DECIMAL(15, 3)) ELSE 0.000 END AS at_bats_per_home_run,
  fetched_at
FROM players
WHERE
  player_id IS NOT NULL
  AND stats_summary IS NOT NULL
  AND JSON_EXTRACT_STRING(player, '$.position.name') NOT IN ('Pitcher')
ORDER BY game_date, game_pk, side DESC, player_id