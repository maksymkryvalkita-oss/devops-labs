#!/usr/bin/env python3
"""Моніторинг: ресурси сервера, стан сервісів і доступність застосунку.

Використання:
  python3 monitor.py            — одна перевірка
  python3 monitor.py --watch 10 — перевірка кожні 10 секунд (Ctrl+C — вихід)
Результати дописуються у monitor.log. Код виходу 1, якщо є проблеми.
"""
import subprocess
import sys
import time
import urllib.request
from datetime import datetime
from pathlib import Path

import psutil

URL = "http://127.0.0.1:8080/"          # адреса застосунку
SERVICES = ["django-demo", "nginx"]      # systemd-сервіси, які мають працювати
LIMITS = {"cpu": 90, "memory": 90, "disk": 90}   # пороги у відсотках
LOG = Path(__file__).with_name("monitor.log")


def check():
    problems = []
    lines = []

    # Ресурси: процесор, памʼять, диск
    usage = {
        "cpu": psutil.cpu_percent(interval=1),
        "memory": psutil.virtual_memory().percent,
        "disk": psutil.disk_usage("/").percent,
    }
    for name, value in usage.items():
        status = "OK" if value < LIMITS[name] else "ПЕРЕВИЩЕНО"
        lines.append(f"{name:<8} {value:5.1f}%  (поріг {LIMITS[name]}%)  {status}")
        if status != "OK":
            problems.append(f"{name} {value}%")

    # Сервіси systemd
    for service in SERVICES:
        state = subprocess.run(["systemctl", "is-active", service],
                               capture_output=True, text=True).stdout.strip()
        lines.append(f"сервіс {service:<12} {state}")
        if state != "active":
            problems.append(f"сервіс {service}: {state}")

    # Доступність застосунку по HTTP
    try:
        start = time.time()
        with urllib.request.urlopen(URL, timeout=5) as response:
            code = response.status
        lines.append(f"HTTP {URL} -> {code} за {time.time() - start:.2f} с")
        if code != 200:
            problems.append(f"HTTP {code}")
    except Exception as error:
        lines.append(f"HTTP {URL} -> помилка: {error}")
        problems.append("застосунок недоступний")

    # Виводимо звіт і дописуємо в лог
    stamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    summary = "ВСЕ ГАРАЗД" if not problems else "ПРОБЛЕМИ: " + "; ".join(problems)
    report = f"[{stamp}] {summary}\n" + "\n".join("  " + line for line in lines)
    print(report)
    with LOG.open("a") as log:
        log.write(report + "\n")
    return not problems


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--watch":
        try:
            while True:
                check()
                time.sleep(int(sys.argv[2]))
        except KeyboardInterrupt:
            print("Моніторинг зупинено")
    else:
        sys.exit(0 if check() else 1)


if __name__ == "__main__":
    main()
