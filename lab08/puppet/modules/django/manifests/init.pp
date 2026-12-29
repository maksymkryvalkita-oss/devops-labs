# Модуль django: розгортання Django-застосунку з GitHub (gunicorn + nginx)
class django (
  String $repo     = 'https://github.com/maksymkryvalkita-oss/django-demo.git',
  String $app_root = '/srv/django-demo',
) {
  $secret = sha1("${trusted['certname']}-django-demo")
  $env = [
    'DJANGO_DEBUG=0',
    "DJANGO_SECRET_KEY=${secret}",
    'DJANGO_ALLOWED_HOSTS=*',
    "DJANGO_DB_PATH=${app_root}/data/db.sqlite3",
    "DJANGO_STATIC_ROOT=${app_root}/data/static",
  ]

  package { ['git', 'python3-venv', 'nginx']:
    ensure => installed,
  }

  file { [$app_root, "${app_root}/data"]:
    ensure => directory,
  }

  # Код: клонуємо один раз, далі при кожному запуску підтягуємо зміни
  exec { 'django-clone':
    command => "/usr/bin/git clone ${repo} ${app_root}/app",
    creates => "${app_root}/app/manage.py",
    require => [Package['git'], File[$app_root]],
  }

  exec { 'django-pull':
    command => "/usr/bin/git -C ${app_root}/app pull -q",
    require => Exec['django-clone'],
  }

  exec { 'django-venv':
    command => "/usr/bin/python3 -m venv ${app_root}/venv",
    creates => "${app_root}/venv/bin/python",
    require => Package['python3-venv'],
  }

  exec { 'django-pip':
    command     => "${app_root}/venv/bin/pip install -q -r ${app_root}/app/requirements.txt",
    refreshonly => true,
    subscribe   => Exec['django-pull'],
    require     => Exec['django-venv'],
  }

  exec { 'django-migrate':
    command     => "${app_root}/venv/bin/python manage.py migrate --noinput",
    cwd         => "${app_root}/app",
    environment => $env,
    refreshonly => true,
    subscribe   => Exec['django-pip'],
    require     => File["${app_root}/data"],
  }

  exec { 'django-collectstatic':
    command     => "${app_root}/venv/bin/python manage.py collectstatic --noinput",
    cwd         => "${app_root}/app",
    environment => $env,
    refreshonly => true,
    subscribe   => Exec['django-migrate'],
  }

  exec { 'django-data-owner':
    command     => "/bin/chown -R www-data:www-data ${app_root}/data",
    refreshonly => true,
    subscribe   => Exec['django-collectstatic'],
  }

  file { "${app_root}/django-demo.env":
    ensure  => file,
    mode    => '0640',
    group   => 'www-data',
    content => join($env, "\n"),
  }

  file { '/etc/systemd/system/django-demo.service':
    ensure  => file,
    content => "[Unit]\nDescription=Django Demo (gunicorn, Puppet)\nAfter=network.target\n\n[Service]\nUser=www-data\nGroup=www-data\nWorkingDirectory=${app_root}/app\nEnvironmentFile=${app_root}/django-demo.env\nRuntimeDirectory=django-demo\nExecStart=${app_root}/venv/bin/gunicorn --workers 2 --bind unix:/run/django-demo/gunicorn.sock demo.wsgi:application\nRestart=always\n\n[Install]\nWantedBy=multi-user.target\n",
  }

  exec { 'systemd-reload':
    command     => '/bin/systemctl daemon-reload',
    refreshonly => true,
    subscribe   => File['/etc/systemd/system/django-demo.service'],
  }

  service { 'django-demo':
    ensure    => running,
    enable    => true,
    require   => Exec['systemd-reload'],
    subscribe => [File["${app_root}/django-demo.env"], Exec['django-data-owner']],
  }

  file { '/etc/nginx/sites-available/django-demo':
    ensure  => file,
    content => "server {\n    listen 80;\n    server_name _;\n    location /static/ {\n        alias ${app_root}/data/static/;\n    }\n    location / {\n        proxy_pass http://unix:/run/django-demo/gunicorn.sock;\n        proxy_set_header Host \$http_host;\n    }\n}\n",
    require => Package['nginx'],
  }

  file { '/etc/nginx/sites-enabled/django-demo':
    ensure  => link,
    target  => '/etc/nginx/sites-available/django-demo',
    require => Package['nginx'],
    notify  => Service['nginx'],
  }

  file { '/etc/nginx/sites-enabled/default':
    ensure  => absent,
    require => Package['nginx'],
  }

  service { 'nginx':
    ensure    => running,
    enable    => true,
    subscribe => [File['/etc/nginx/sites-available/django-demo'], File['/etc/nginx/sites-enabled/default']],
  }
}
