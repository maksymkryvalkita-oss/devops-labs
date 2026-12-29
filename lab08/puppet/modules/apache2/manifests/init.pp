# Модуль apache2: веб-сервер Apache2 зі сторінкою index.php
class apache2 {
  package { 'apache2':
    ensure => installed,
  }

  service { 'apache2':
    ensure  => running,
    enable  => true,
    require => Package['apache2'],
  }

  # Прибираємо стандартну сторінку, щоб відкривався index.php
  file { '/var/www/html/index.html':
    ensure  => absent,
    require => Package['apache2'],
  }

  file { '/var/www/html/index.php':
    ensure  => file,
    mode    => '0644',
    content => "<?php\necho '<h1>Apache2 + PHP (Puppet)</h1>';\necho '<p>Current PHP version: ' . phpversion() . '</p>';\n",
    require => Package['apache2'],
  }
}
