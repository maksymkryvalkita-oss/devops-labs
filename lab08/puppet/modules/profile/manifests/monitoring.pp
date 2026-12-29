# Профіль monitoring: утиліти моніторингу і повідомлення при вході
class profile::monitoring {
  package { ['htop', 'sysstat']:
    ensure => installed,
  }

  file { '/etc/motd':
    ensure  => file,
    content => "Вузол моніторингу ${trusted['certname']}, налаштовано Puppet\n",
  }
}
