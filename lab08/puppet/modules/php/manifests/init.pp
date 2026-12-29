# Модуль php: PHP і модуль PHP для Apache2
class php {
  package { ['php', 'libapache2-mod-php']:
    ensure  => installed,
    require => Package['apache2'],
    notify  => Service['apache2'],
  }
}
