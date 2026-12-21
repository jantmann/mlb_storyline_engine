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
  JSON_EXTRACT_STRING(player, '$.stats.pitching.note') AS stats_note,
  JSON_EXTRACT_STRING(player, '$.stats.pitching.summary') AS stats_summary,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.gamesPlayed') AS INTEGER) AS games_played,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.gamesStarted') AS INTEGER) AS games_started,
  JSON_EXTRACT_STRING(player, '$.stats.pitching.inningsPitched')   AS innings_pitched,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.hits') AS INTEGER) AS hits_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.runs') AS INTEGER) AS runs_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.earnedRuns') AS INTEGER) AS earned_runs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.baseOnBalls') AS INTEGER) AS walks,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.strikeOuts') AS INTEGER) AS strike_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.homeRuns') AS INTEGER) AS home_runs_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.triples') AS INTEGER) AS triples_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.doubles') AS INTEGER) AS doubles_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.battersFaced') AS INTEGER) AS batters_faced,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.outs') AS INTEGER) AS outs_recorded,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.atBats') AS INTEGER) AS at_bats,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.numberOfPitches') AS INTEGER) AS pitch_count,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.strikes') AS INTEGER) AS strikes,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.balls') AS INTEGER) AS balls,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.strikePercentage') AS FLOAT) AS strike_percentage,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.groundOuts') AS INTEGER) AS ground_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.airOuts') AS INTEGER) AS air_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.flyOuts') AS INTEGER) AS fly_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.lineOuts') AS INTEGER) AS line_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.popOuts') AS INTEGER) AS pop_outs,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.intentionalWalks') AS INTEGER)   AS intentional_walks,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.hitByPitch') AS INTEGER) AS hit_by_pitch,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.hitBatsmen') AS INTEGER) AS hit_batsmen,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.balks') AS INTEGER) AS balks,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.wildPitches') AS INTEGER) AS wild_pitches,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.passedBall') AS INTEGER) AS passed_balls,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.caughtStealing') AS INTEGER) AS caught_stealing,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.stolenBases') AS INTEGER) AS stolen_bases_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.stolenBasePercentage') AS FLOAT) AS stolen_base_percentage,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.sacBunts') AS INTEGER) AS sac_bunts,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.sacFlies') AS INTEGER) AS sac_flies,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.pickoffs') AS INTEGER) AS pickoffs,
  JSON_EXTRACT_STRING(player, '$.stats.pitching.runsScoredPer9') AS runs_scored_per_9,
  JSON_EXTRACT_STRING(player, '$.stats.pitching.homeRunsPer9') AS home_runs_per_9,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.wins') AS INTEGER)   AS wins,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.losses') AS INTEGER) AS losses,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.saveOpportunities') AS INTEGER)   AS save_opportunities,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.saves') AS INTEGER) AS saves,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.blownSaves') AS INTEGER)   AS blown_saves,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.holds') AS INTEGER) AS holds,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.inheritedRunnersScored') AS INTEGER) AS inherited_runners_scored,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.catchersInterference') AS INTEGER) AS catchers_interference,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.gamesPitched') AS INTEGER) AS games_pitched,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.completeGames') AS INTEGER) AS complete_games,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.shutouts') AS INTEGER) AS shutouts,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.rbi') AS INTEGER) AS rbi_allowed,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.gamesFinished') AS INTEGER) AS games_finished,
  TRY_CAST(JSON_EXTRACT_STRING(player, '$.stats.pitching.inheritedRunners') AS INTEGER) AS inherited_runners,
  fetched_at
FROM players
WHERE
  player_id IS NOT NULL
  AND COALESCE(stats_note, stats_summary) IS NOT NULL
  AND JSON_EXTRACT_STRING(player, '$.position.name') IN ('Pitcher', 'Two-Way Player')
ORDER BY game_date, game_pk, side DESC, player_id