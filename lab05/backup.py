#!/usr/bin/env python3
"""Резервна копія бази даних застосунку (запускати через sudo).

Використання: sudo python3 backup.py
Копії зберігаються в /srv/django-demo/backups, залишаються 5 останніх.
"""
import sqlite3
from datetime import datetime
from pathlib import Path

DB = Path("/srv/django-demo/shared/db.sqlite3")
BACKUPS = Path("/srv/django-demo/backups")
KEEP = 5


def main():
    BACKUPS.mkdir(parents=True, exist_ok=True)
    target = BACKUPS / f"db-{datetime.now():%Y%m%d-%H%M%S}.sqlite3"
    # Вбудований механізм backup у sqlite3 коректно копіює базу, навіть якщо вона зараз використовується
    with sqlite3.connect(DB) as source, sqlite3.connect(target) as dest:
        source.backup(dest)
    print(f"Створено резервну копію {target} ({target.stat().st_size} байт)")
    for old in sorted(BACKUPS.glob("db-*.sqlite3"))[:-KEEP]:
        old.unlink()
        print(f"Видалено стару копію {old.name}")


if __name__ == "__main__":
    main()
