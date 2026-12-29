# Модуль mysql: сервер баз даних MariaDB (сумісний з MySQL)
class mysql {
  package { 'mariadb-server':
    ensure => installed,
  }

  file { '/etc/mysql/mariadb.conf.d/99-lab.cnf':
    ensure  => file,
    mode    => '0644',
    content => "[mysqld]\nport = 3306\nbind-address = 0.0.0.0\nmax_connections = 200\ninnodb_buffer_pool_size = 128M\nserver_id = 1\n",
    require => Package['mariadb-server'],
    notify  => Service['mariadb'],
  }

  service { 'mariadb':
    ensure  => running,
    enable  => true,
    require => Package['mariadb-server'],
  }

  exec { 'create-labdb':
    command => '/usr/bin/mysql -e "CREATE DATABASE labdb"',
    unless  => '/usr/bin/mysql -e "USE labdb"',
    require => Service['mariadb'],
  }
}
