# Apache2 уже займає порт 80, тому nginx слухає 9080.
# Конфігурацію кладемо ДО встановлення пакета: інакше nginx спробує стартувати на порту 80 і встановлення впаде.
directory "/etc/nginx/sites-available" do
  recursive true
end

directory "/etc/nginx/sites-enabled" do
  recursive true
end

# Інструкція для створення файлу конфігурації Nginx
template "/etc/nginx/sites-available/lab" do
  source "default.conf.erb"
  mode "0644"
end

# Інструкція для створення посилання на файл конфігурації Nginx
link "/etc/nginx/sites-enabled/default" do
  to "/etc/nginx/sites-available/lab"
end

# Сторінка, яку віддає nginx
directory "/var/www/html/dynamic" do
  recursive true
end

file "/var/www/html/dynamic/index.html" do
  content "<h1>Dynamic content from Nginx (port 9080)</h1>\n"
  mode "0644"
end

# Інструкція для встановлення Nginx
package "nginx"

# Інструкція для запуску Nginx
service "nginx" do
  action [:enable, :start]
  subscribes :reload, "template[/etc/nginx/sites-available/lab]"
end
