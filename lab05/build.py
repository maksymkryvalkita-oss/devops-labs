#!/usr/bin/env python3
"""Збірка: перевірка і тести проєкту, створення архіву для розгортання.

Використання: python3 build.py <шлях_до_проєкту>
Результат: dist/django-demo-<коміт>.tar.gz
"""
import subprocess
import sys
from pathlib import Path


def run(cmd, cwd):
    """Виконує команду, показує її і зупиняє збірку при помилці."""
    print(f"$ {' '.join(cmd)}")
    result = subprocess.run(cmd, cwd=cwd)
    if result.returncode != 0:
        sys.exit(f"Збірку зупинено: команда завершилася з кодом {result.returncode}")


def main():
    if len(sys.argv) != 2:
        sys.exit("Використання: python3 build.py <шлях_до_проєкту>")
    project = Path(sys.argv[1]).expanduser().resolve()
    python = project / "venv" / "bin" / "python"

    print("1. Встановлення залежностей")
    run([str(python), "-m", "pip", "install", "-q", "-r", "requirements.txt"], project)

    print("2. Перевірка конфігурації Django")
    run([str(python), "manage.py", "check"], project)

    print("3. Автоматичні тести")
    run([str(python), "manage.py", "test"], project)

    print("4. Архів для розгортання з останнього коміту Git")
    commit = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=project,
                            capture_output=True, text=True, check=True).stdout.strip()
    dist = Path(__file__).with_name("dist")
    dist.mkdir(exist_ok=True)
    archive = dist / f"django-demo-{commit}.tar.gz"
    run(["git", "archive", "--format=tar.gz", "-o", str(archive), "HEAD"], project)

    print(f"Збірку завершено: {archive}")


if __name__ == "__main__":
    main()
