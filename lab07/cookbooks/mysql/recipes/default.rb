# Інструкція для встановлення MySQL: у Debian 12 це MariaDB, сумісна з MySQL
package "mariadb-server"

# Каталог для бінарного журналу (log_bin): у Debian 12 його немає за замовчуванням
directory "/var/log/mysql" do
  owner "mysql"
  group "adm"
  mode "2750"
end

# Інструкція для створення конфігурації MySQL
template "/etc/mysql/mariadb.conf.d/99-lab.cnf" do
  source "my.cnf.erb"
  mode "0644"
  notifies :restart, "service[mariadb]"
end

# Інструкція для запуску MySQL
service "mariadb" do
  action [:enable, :start]
end
