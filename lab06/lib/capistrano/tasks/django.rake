# Задачі Capistrano для Django-застосунку
require "securerandom"
require "stringio"

# Команда manage.py зі змінними середовища з shared/.env
def manage(command)
  "cd #{release_path} && set -a && . #{shared_path}/.env && set +a && " \
    "#{fetch(:python_path)} manage.py #{command}"
end

namespace :server do
  desc "Одноразова підготовка сервера: пакети, каталоги, .env, systemd-сервіс"
  task :setup do
    on roles(:app) do
      execute :sudo, "apt-get update -qq"
      execute :sudo, "DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git python3-venv nginx"
      execute :sudo, "mkdir -p #{fetch(:deploy_to)}"
      execute :sudo, "chown vagrant:vagrant #{fetch(:deploy_to)}"
      execute :mkdir, "-p", "#{shared_path}/backups"
      # Файл зі змінними середовища створюємо один раз: секретний ключ не змінюється між розгортаннями
      unless test("[ -f #{shared_path}/.env ]")
        env = <<~ENV
          DJANGO_DEBUG=#{fetch(:django_debug)}
          DJANGO_SECRET_KEY=#{SecureRandom.hex(32)}
          DJANGO_ALLOWED_HOSTS=*
          DJANGO_DB_PATH=#{shared_path}/db.sqlite3
          DJANGO_STATIC_ROOT=#{shared_path}/static
        ENV
        upload! StringIO.new(env), "#{shared_path}/.env"
      end
      upload! "config/django-demo.service", "/tmp/django-demo.service"
      execute :sudo, "mv /tmp/django-demo.service /etc/systemd/system/django-demo.service"
      execute :sudo, "systemctl daemon-reload"
      execute :sudo, "systemctl enable django-demo"
      execute :sudo, "rm -f /etc/nginx/sites-enabled/default"
    end
  end
end

namespace :nginx do
  desc "Upload Nginx configuration"
  task :upload_config do
    on roles(:app) do
      # Завантажуємо конфігурацію nginx з проєкту і вмикаємо сайт
      upload! "config/nginx.conf", "#{shared_path}/nginx.conf"
      execute :sudo, "ln -nfs #{shared_path}/nginx.conf /etc/nginx/sites-available/django-demo"
      execute :sudo, "ln -nfs /etc/nginx/sites-available/django-demo /etc/nginx/sites-enabled/django-demo"
      execute :sudo, "nginx -t"
      execute :sudo, "systemctl reload nginx"
    end
  end
end

namespace :deploy do
  desc "Install Python dependencies"
  task :install_dependencies do
    on roles(:app) do
      unless test("[ -x #{fetch(:python_path)} ]")
        execute "python3 -m venv #{fetch(:venv_path)}"
      end
      within release_path do
        execute fetch(:python_path), "-m pip install -q -r requirements.txt"
      end
    end
  end

  desc "Run tests before release"
  task :run_tests do
    on roles(:app) do
      execute manage("test")
    end
  end

  desc "Back up database before migrations"
  task :backup_database do
    on roles(:db) do
      if test("[ -f #{shared_path}/db.sqlite3 ]")
        execute :cp, "#{shared_path}/db.sqlite3 #{shared_path}/backups/db-#{File.basename(release_path)}.sqlite3"
      end
    end
  end

  desc "Run database migrations"
  task :migrate_database do
    on roles(:db) do
      execute manage("migrate --noinput")
    end
  end

  desc "Collect static files"
  task :collect_static do
    on roles(:app) do
      execute manage("collectstatic --noinput")
    end
  end

  desc "Restart Gunicorn server"
  task :restart_gunicorn do
    on roles(:app) do
      execute :sudo, "systemctl restart django-demo"
    end
  end
end

# Порядок виконання задач під час розгортання
after "deploy:updated", "deploy:install_dependencies"
after "deploy:install_dependencies", "deploy:run_tests"
after "deploy:run_tests", "deploy:backup_database"
after "deploy:backup_database", "deploy:migrate_database"
after "deploy:migrate_database", "deploy:collect_static"
after "deploy:publishing", "nginx:upload_config"
after "deploy:published", "deploy:restart_gunicorn"
