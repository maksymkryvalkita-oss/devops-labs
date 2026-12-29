# Модуль memcached: сервер кешування в памʼяті
class memcached (
  Integer $memory_mb = 128,
) {
  package { 'memcached':
    ensure => installed,
  }

  file { '/etc/memcached.conf':
    ensure  => file,
    content => "-d\nlogfile /var/log/memcached.log\n-m ${memory_mb}\n-p 11211\n-u memcache\n-l 0.0.0.0\n",
    require => Package['memcached'],
    notify  => Service['memcached'],
  }

  service { 'memcached':
    ensure  => running,
    enable  => true,
    require => Package['memcached'],
  }
}
