# Розгортання Django-застосунку з GitHub: gunicorn + nginx
root = node["django"]["root"]
env = {
  "DJANGO_DEBUG" => "0",
  "DJANGO_SECRET_KEY" => node["django"]["secret_key"],
  "DJANGO_ALLOWED_HOSTS" => "*",
  "DJANGO_DB_PATH" => "#{root}/data/db.sqlite3",
  "DJANGO_STATIC_ROOT" => "#{root}/data/static",
}

package %w(git python3-venv nginx)

directory root
directory "#{root}/data"

# Віртуальне середовище створюємо до коду, щоб ланцюжок після git-оновлення працював одразу
execute "create-venv" do
  command "python3 -m venv #{root}/venv"
  creates "#{root}/venv/bin/python"
end

# Код з GitHub; якщо він змінився — встановлюємо залежності, міграції, статику
git "#{root}/app" do
  repository node["django"]["repo"]
  revision "main"
  action :sync
  notifies :run, "execute[pip-install]", :immediately
end

execute "pip-install" do
  command "#{root}/venv/bin/pip install -q -r #{root}/app/requirements.txt"
  action :nothing
  notifies :run, "execute[migrate]", :immediately
end

execute "migrate" do
  command "#{root}/venv/bin/python manage.py migrate --noinput"
  cwd "#{root}/app"
  environment env
  action :nothing
  notifies :run, "execute[collectstatic]", :immediately
end

execute "collectstatic" do
  command "#{root}/venv/bin/python manage.py collectstatic --noinput"
  cwd "#{root}/app"
  environment env
  action :nothing
  notifies :run, "execute[data-owner]", :immediately
end

execute "data-owner" do
  command "chown -R www-data:www-data #{root}/data"
  action :nothing
  notifies :restart, "service[django-demo]", :delayed
end

file "#{root}/django-demo.env" do
  content env.map { |k, v| "#{k}=#{v}" }.join("\n") + "\n"
  mode "0640"
  group "www-data"
  notifies :restart, "service[django-demo]", :delayed
end

template "/etc/systemd/system/django-demo.service" do
  source "django-demo.service.erb"
  variables(root: root)
  notifies :run, "execute[systemd-reload]", :immediately
  notifies :restart, "service[django-demo]", :delayed
end

execute "systemd-reload" do
  command "systemctl daemon-reload"
  action :nothing
end

service "django-demo" do
  action [:enable, :start]
end

template "/etc/nginx/sites-available/django-demo" do
  source "nginx.conf.erb"
  variables(root: root)
  notifies :reload, "service[nginx]", :delayed
end

link "/etc/nginx/sites-enabled/django-demo" do
  to "/etc/nginx/sites-available/django-demo"
  notifies :reload, "service[nginx]", :delayed
end

file "/etc/nginx/sites-enabled/default" do
  action :delete
  notifies :reload, "service[nginx]", :delayed
end

service "nginx" do
  action [:enable, :start]
end
