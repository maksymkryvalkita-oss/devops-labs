# Інструкція для встановлення PHP
package "php"

# Інструкція для встановлення PHP-модуля для Apache2
package "libapache2-mod-php" do
  notifies :restart, "service[apache2]"
end
