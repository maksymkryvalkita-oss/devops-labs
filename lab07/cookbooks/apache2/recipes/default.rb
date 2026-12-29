# Інструкція для встановлення Apache2
package "apache2"

# Інструкція для запуску Apache2
service "apache2" do
  action [:enable, :start]
end

# Модулі проксі для перенаправлення /dynamic на nginx
execute "a2enmod proxy proxy_http" do
  not_if "test -e /etc/apache2/mods-enabled/proxy_http.load"
  notifies :restart, "service[apache2]"
end

# Інструкція для створення файлу конфігурації Apache2
template "/etc/apache2/sites-available/lab.conf" do
  source "default.conf.erb"
  mode "0644"
  notifies :restart, "service[apache2]"
end

# Вимикаємо стандартний сайт і вмикаємо свій
execute "a2dissite 000-default" do
  only_if "test -e /etc/apache2/sites-enabled/000-default.conf"
  notifies :restart, "service[apache2]"
end

link "/etc/apache2/sites-enabled/lab.conf" do
  to "/etc/apache2/sites-available/lab.conf"
  notifies :restart, "service[apache2]"
end

directory "/var/www/html" do
  owner "root"
  group "root"
  mode "0755"
end

# Скопійовані файли index
cookbook_file "/var/www/html/index.html" do
  source "index.html"
  mode "0644"
end

cookbook_file "/var/www/html/index.php" do
  source "index.php"
  mode "0644"
end
