# config/deploy.rb — спільні налаштування розгортання Django-застосунку
set :application, "django-demo"
set :repo_url, "https://github.com/maksymkryvalkita-oss/django-demo.git"
set :branch, "main"                       # гілка для розгортання
set :deploy_to, "/var/www/django-demo"    # каталог на сервері
set :keep_releases, 3                     # скільки версій зберігати для відкату

# Шляхи до віртуального середовища і Python на сервері
set :venv_path, -> { "#{shared_path}/venv" }
set :python_path, -> { "#{fetch(:venv_path)}/bin/python" }
