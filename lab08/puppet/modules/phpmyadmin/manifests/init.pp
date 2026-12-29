# Модуль phpmyadmin: веб-інтерфейс для керування базами даних
class phpmyadmin {
  # Відповіді інсталятору заздалегідь, щоб встановлення пройшло без питань
  exec { 'phpmyadmin-preseed':
    command => '/bin/sh -c "echo phpmyadmin phpmyadmin/dbconfig-install boolean false | debconf-set-selections && echo phpmyadmin phpmyadmin/reconfigure-webserver multiselect apache2 | debconf-set-selections"',
    unless  => '/usr/bin/dpkg -s phpmyadmin',
  }

  package { 'phpmyadmin':
    ensure  => installed,
    require => [Exec['phpmyadmin-preseed'], Package['mariadb-server']],
  }
}
