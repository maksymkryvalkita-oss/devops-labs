#!/usr/bin/env python3
"""Розгортання архіву збірки на цьому сервері (запускати через sudo).

Використання:
  sudo python3 deploy.py <архів.tar.gz> <dev|prod>   — розгорнути нову версію
  sudo python3 deploy.py --rollback                 — повернутися до попередньої версії
Структура на сервері:
  /srv/django-demo/releases/<час>/ — версії застосунку
  /srv/django-demo/current        — посилання на активну версію
  /srv/django-demo/shared/        — база даних, статичні файли, .env
  /srv/django-demo/venv/          — віртуальне середовище Python
"""
import os
import shutil
import subprocess
import sys
import tarfile
from datetime import datetime
from pathlib import Path

APP_ROOT = Path("/srv/django-demo")
RELEASES = APP_ROOT / "releases"
SHARED = APP_ROOT / "shared"
VENV = APP_ROOT / "venv"
CURRENT = APP_ROOT / "current"
KEEP_RELEASES = 3   # скільки останніх версій зберігати
GENERATED = Path(__file__).with_name("generated")


def run(cmd, cwd=None, env_file=None):
    """Виконує команду; для manage.py підставляє змінні з .env-файлу."""
    print(f"$ {' '.join(map(str, cmd))}")
    env = None
    if env_file:
        env = dict(os.environ)
        env.update(line.split("=", 1) for line in Path(env_file).read_text().splitlines() if "=" in line)
    subprocess.run(list(map(str, cmd)), cwd=cwd, env=env, check=True)


def switch_to(release):
    """Атомарно перемикає посилання current на вказану версію і перезапускає сервіс."""
    tmp_link = APP_ROOT / "current_tmp"
    if tmp_link.is_symlink():
        tmp_link.unlink()
    tmp_link.symlink_to(release)
    tmp_link.replace(CURRENT)
    run(["systemctl", "restart", "django-demo"])
    print(f"Активна версія: {release.name}")


def deploy(archive, env_name):
    configs = GENERATED / env_name
    if not configs.exists():
        sys.exit(f"Спершу згенеруйте конфігурацію: python3 config_manager.py {env_name}")

    # 1. Каталоги і нова версія з архіву
    release = RELEASES / datetime.now().strftime("%Y%m%d%H%M%S")
    release.mkdir(parents=True)
    SHARED.mkdir(parents=True, exist_ok=True)
    with tarfile.open(archive) as tar:
        try:
            tar.extractall(release, filter="data")   # безпечне розпакування (Python 3.11.4+)
        except TypeError:
            tar.extractall(release)                  # старіші версії Python
    print(f"Розпаковано {archive} у {release}")

    # 2. Конфігурація: .env, systemd-сервіс, сайт nginx
    shutil.copy(configs / "django-demo.env", SHARED / "django-demo.env")
    shutil.copy(configs / "django-demo.service", "/etc/systemd/system/django-demo.service")
    shutil.copy(configs / "nginx-django-demo.conf", "/etc/nginx/sites-available/django-demo")
    site = Path("/etc/nginx/sites-enabled/django-demo")
    if not site.exists():
        site.symlink_to("/etc/nginx/sites-available/django-demo")

    # 3. Віртуальне середовище і залежності
    if not VENV.exists():
        run([sys.executable, "-m", "venv", VENV])
    run([VENV / "bin" / "pip", "install", "-q", "-r", release / "requirements.txt"])

    # 4. Міграції бази даних і статичні файли
    env_file = SHARED / "django-demo.env"
    run([VENV / "bin" / "python", "manage.py", "migrate", "--noinput"], cwd=release, env_file=env_file)
    run([VENV / "bin" / "python", "manage.py", "collectstatic", "--noinput"], cwd=release, env_file=env_file)
    run(["chown", "-R", "www-data:www-data", SHARED])

    # 5. Перемикання на нову версію і перезапуск сервісів
    run(["systemctl", "daemon-reload"])
    run(["systemctl", "enable", "-q", "django-demo"])
    switch_to(release)
    run(["nginx", "-t"])
    run(["systemctl", "reload", "nginx"])

    # 6. Прибирання старих версій
    releases = sorted(RELEASES.iterdir())
    for old in releases[:-KEEP_RELEASES]:
        shutil.rmtree(old)
        print(f"Видалено стару версію {old.name}")
    print("Розгортання завершено")


def rollback():
    releases = sorted(RELEASES.iterdir())
    active = CURRENT.resolve()
    if active not in releases or releases.index(active) == 0:
        sys.exit("Немає попередньої версії для відкату")
    previous = releases[releases.index(active) - 1]
    print(f"Відкат з {active.name} на {previous.name}")
    switch_to(previous)


def main():
    if len(sys.argv) == 2 and sys.argv[1] == "--rollback":
        rollback()
    elif len(sys.argv) == 3:
        deploy(Path(sys.argv[1]).resolve(), sys.argv[2])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
