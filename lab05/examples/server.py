# server.py — вибір порту залежно від середовища
import sys
import config
environment = sys.argv[1] if len(sys.argv) > 1 else 'development'
port = config.DEVELOPMENT_PORT if environment == 'development' else config.PRODUCTION_PORT
print(f'Середовище: {environment}, сервер слухатиме порт {port}')
