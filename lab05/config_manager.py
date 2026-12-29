#!/usr/bin/env python3
"""Керування конфігурацією: генерує файли налаштувань застосунку для вибраного середовища.

Використання: python3 config_manager.py dev|prod
Результат: каталог generated/<середовище>/ з файлами:
  django-demo.env       — змінні середовища для Django (DEBUG, SECRET_KEY, ...)
  nginx-django-demo.conf — конфігурація nginx
  django-demo.service   — systemd-сервіс для gunicorn
"""
import json
import secrets
import sys
from pathlib import Path
from string import Template

APP_ROOT = "/srv/django-demo"   # куди розгортається застосунок

ENV_TEMPLATE = Template("""DJANGO_DEBUG=$debug
DJANGO_SECRET_KEY=$secret_key
DJANGO_ALLOWED_HOSTS=$allowed_hosts
DJANGO_DB_PATH=$app_root/shared/db.sqlite3
DJANGO_STATIC_ROOT=$app_root/shared/static
""")

NGINX_TEMPLATE = Template("""server {
    listen $port;
    server_name _;

    location /static/ {
        alias $app_root/shared/static/;
    }

    location / {
        proxy_pass http://unix:/run/django-demo/gunicorn.sock;
        proxy_set_header Host $$http_host;
        proxy_set_header X-Forwarded-For $$proxy_add_x_forwarded_for;
    }
}
""")

SERVICE_TEMPLATE = Template("""[Unit]
Description=Django Demo (gunicorn)
After=network.target

[Service]
User=www-data
Group=www-data
WorkingDirectory=$app_root/current
EnvironmentFile=$app_root/shared/django-demo.env
RuntimeDirectory=django-demo
ExecStart=$app_root/venv/bin/gunicorn --workers $workers --bind unix:/run/django-demo/gunicorn.sock demo.wsgi:application
Restart=always

[Install]
WantedBy=multi-user.target
""")


def main():
    # Перевіряємо аргумент: назву середовища
    if len(sys.argv) != 2:
        sys.exit("Використання: python3 config_manager.py dev|prod")
    env_name = sys.argv[1]

    # Читаємо параметри всіх середовищ з config.json
    settings = json.loads(Path(__file__).with_name("config.json").read_text())
    if env_name not in settings:
        sys.exit(f"Невідоме середовище '{env_name}'. Доступні: {', '.join(settings)}")
    params = dict(settings[env_name], app_root=APP_ROOT)

    out_dir = Path(__file__).with_name("generated") / env_name
    out_dir.mkdir(parents=True, exist_ok=True)

    # Секретний ключ генеруємо один раз і зберігаємо між запусками
    env_file = out_dir / "django-demo.env"
    old_key = None
    if env_file.exists():
        for line in env_file.read_text().splitlines():
            if line.startswith("DJANGO_SECRET_KEY="):
                old_key = line.split("=", 1)[1]
    params["secret_key"] = old_key or secrets.token_urlsafe(50)

    # Підставляємо параметри в шаблони і записуємо файли
    files = {
        "django-demo.env": ENV_TEMPLATE,
        "nginx-django-demo.conf": NGINX_TEMPLATE,
        "django-demo.service": SERVICE_TEMPLATE,
    }
    for name, template in files.items():
        (out_dir / name).write_text(template.substitute(params))
        print(f"Створено {out_dir / name}")
    print(f"Конфігурацію для середовища '{env_name}' згенеровано")


if __name__ == "__main__":
    main()
