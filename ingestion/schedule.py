import json
import sys
from datetime import datetime, timezone
from pathlib import Path

import duckdb
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

BASE_URL = "https://statsapi.mlb.com/api/v1/schedule"
RAW_DIR = Path("raw/schedule")
DB_PATH = "dev.duckdb"

def make_session() -> requests.Session:
    """Session with retries/backoff and a descriptive User-Agent."""
    session = requests.Session()
    retries = Retry(total = 5, backoff_factor = 1, status_forcelist = [429, 500, 502, 503, 504])
    session.mount("https://", HTTPAdapter(max_retries = retries))
    session.headers["User-Agent"] = "bullpen-brief/0.1 (personal portfolio project)"
    return session

def fetch_schedule(session: requests.Session, game_date: str) -> dict:
    params = {"sportId": 1, "date": game_date}
    resp = session.get(BASE_URL, params=params, timeout=30)
    resp.raise_for_status()
    return resp.json()

def save_raw(payload: dict, game_date: str) -> Path:
    """Write the response untouched, partitioned by date. Re-running overwrites."""
    path = RAW_DIR / f"date={game_date}" / "schedule.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload))
    return path

def load_to_duckdb(path: Path, game_date: str) -> None:
    con = duckdb.connect(DB_PATH)
    con.execute("CREATE SCHEMA IF NOT EXISTS raw")
    con.execute("""
        CREATE TABLE IF NOT EXISTS raw.schedule (
            game_date DATE,
            fetched_at TIMESTAMP,
            payload JSON
        )
    """)
    # Idempotent: replace this date's partition, never append duplicates
    con.execute("BEGIN")
    con.execute("DELETE FROM raw.schedule WHERE game_date = ?", [game_date])
    con.execute(
        "INSERT INTO raw.schedule VALUES (?, ?, ?)",
        [game_date, datetime.now(timezone.utc), path.read_text()],
    )
    con.execute("COMMIT")
    con.close()

if __name__ == "__main__":
    game_date = sys.argv[1] if len(sys.argv) > 1 else "2026-09-01"
    
    session = make_session()
    payload = fetch_schedule(session, game_date)
    path = save_raw(payload, game_date)
    load_to_duckdb(path, game_date)
    print(f"Loaded {game_date}: {payload.get('totalGames')} games")