# Модуль nginx: зворотний проксі на порту 8081 перед Apache2 (порт 80 зайнятий Apache)
class nginx {
  # Конфігурацію кладемо ДО встановлення пакета: інакше nginx спробує стартувати на зайнятому порту 80
  file { ['/etc/nginx', '/etc/nginx/sites-enabled']:
    ensure => directory,
  }

  file { '/etc/nginx/sites-enabled/default':
    ensure  => file,
    content => "server {\n    listen 8081;\n    server_name _;\n    location / {\n        proxy_pass http://127.0.0.1:80;\n        proxy_set_header Host \$host;\n    }\n}\n",
    before  => Package['nginx'],
    notify  => Service['nginx'],
  }

  package { 'nginx':
    ensure => installed,
  }

  service { 'nginx':
    ensure  => running,
    enable  => true,
    require => Package['nginx'],
  }
}
