import argparse
import json
import time
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import duckdb
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

BASE_URL = "https://statsapi.mlb.com/api/v1/game/{game_pk}/boxscore"
RAW_DIR = Path("raw/boxscore")
DB_PATH = "dev.duckdb"

def make_session() -> requests.Session:
    """Session with retries/backoff and a descriptive User-Agent."""
    session = requests.Session()
    retries = Retry(total = 5, backoff_factor = 1, status_forcelist = [429, 500, 502, 503, 504])
    session.mount("https://", HTTPAdapter(max_retries = retries))
    session.headers["User-Agent"] = "bullpen-brief/0.1 (personal portfolio project)"
    return session

def ensure_tables() -> None:
    """Create the raw schema and tables if they don't exist yet."""
    con = duckdb.connect(DB_PATH)
    con.execute("CREATE SCHEMA IF NOT EXISTS raw")
    con.execute("""
        CREATE TABLE IF NOT EXISTS raw.schedule (
            game_date DATE, fetched_at TIMESTAMP, payload JSON
        )
    """)
    con.execute("""
        CREATE TABLE IF NOT EXISTS raw.boxscore (
            game_pk BIGINT, game_date DATE, fetched_at TIMESTAMP, payload JSON
        )
    """)
    con.close()

def get_games_to_fetch(start: date, end: date) -> list[tuple[str, int]]:
    """Games in raw.schedule for the date range that have no boxscore loaded yet."""
    con = duckdb.connect(DB_PATH, read_only=True)
    rows = con.execute(
        """
        WITH scheduled AS (
            SELECT
                game_date,
                CAST(json_extract_string(game, '$.gamePk') AS BIGINT) AS game_pk,
                json_extract_string(game, '$.status.detailedState') AS detailed_state
            FROM (
                SELECT game_date,
                       unnest(CAST(json_extract(payload, '$.dates[0].games') AS JSON[])) AS game
                FROM raw.schedule
                WHERE game_date BETWEEN ? AND ?
            )
        )
        SELECT CAST(s.game_date AS VARCHAR), s.game_pk
        FROM scheduled s
        LEFT JOIN raw.boxscore b ON b.game_pk = s.game_pk
        WHERE s.detailed_state = 'Final'
          AND b.game_pk IS NULL
        ORDER BY 1, 2
        """,
        [start, end],
    ).fetchall()
    con.close()
    return rows

def fetch_boxscore(session: requests.Session, game_pk: int) -> str:
    resp = session.get(BASE_URL.format(game_pk=game_pk), timeout=30)
    resp.raise_for_status()
    return resp.text  # raw text, not re-serialized

def save_raw(raw_text: str, game_date: str, game_pk: int) -> Path:
    """Write the response untouched, partitioned by date and game. Re-running overwrites."""
    path = RAW_DIR / f"date={game_date}" / f"game_pk={game_pk}" / "boxscore.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(raw_text, encoding="utf-8")
    return path

def load_to_duckdb(path: Path, game_date: str, game_pk: int) -> None:
    con = duckdb.connect(DB_PATH)
    con.execute("CREATE SCHEMA IF NOT EXISTS raw")
    con.execute("""
        CREATE TABLE IF NOT EXISTS raw.boxscore (
            game_pk BIGINT,
            game_date DATE,
            fetched_at TIMESTAMP,
            payload JSON
        )
    """)
    # Idempotent: replace this game's row, never append duplicates
    con.execute("BEGIN")
    con.execute("DELETE FROM raw.boxscore WHERE game_pk = ?", [game_pk])
    con.execute(
        "INSERT INTO raw.boxscore VALUES (?, ?, ?, ?)",
        [game_pk, game_date, datetime.now(timezone.utc), path.read_text(encoding="utf-8")],
    )
    con.execute("COMMIT")
    con.close()

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Load MLB boxscores into DuckDB.")
    parser.add_argument("--start", type=date.fromisoformat, help="First date, YYYY-MM-DD")
    parser.add_argument("--end", type=date.fromisoformat, help="Last date, YYYY-MM-DD")
    args = parser.parse_args()

    # Default (the daily run): yesterday and today
    today = date.today()
    start = args.start or today - timedelta(days=1)
    end = args.end or args.start or today  # one date if only --start is given

    ensure_tables()
    games = get_games_to_fetch(start, end)
    print(f"Found {len(games)} games between {start} and {end}")

    session = make_session()
    loaded, skipped, failures = 0, 0, []
    for game_date, game_pk in games:
        try:
            raw_text = fetch_boxscore(session, game_pk)
            if "teams" not in json.loads(raw_text):
                print(f"SKIPPED game {game_pk} ({game_date}): no boxscore data")
                skipped += 1
            else:
                path = save_raw(raw_text, game_date, game_pk)
                load_to_duckdb(path, game_date, game_pk)
                loaded += 1
                print(f"Loaded game {game_pk} ({game_date})")
        except requests.HTTPError as e:
            if e.response is not None and e.response.status_code == 404:
                print(f"SKIPPED game {game_pk} ({game_date}): 404")
                skipped += 1
            else:
                failures.append((game_pk, str(e)))
                print(f"FAILED game {game_pk}: {e}")
        except requests.RequestException as e:
            failures.append((game_pk, str(e)))
            print(f"FAILED game {game_pk}: {e}")
        time.sleep(1)  # be polite to MLB's servers between calls

    print(f"Done: {loaded} loaded, {skipped} skipped, {len(failures)} failed")
    if failures:
        raise SystemExit(1)