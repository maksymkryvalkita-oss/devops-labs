# site.pp — визначення вузлів: роль вузла обирається за його імʼям (certname)
node /web/ {
  include role::web
}

node /mysql/ {
  include role::mysql
}

node /memcached/ {
  include role::memcached
}

node /django/ {
  include role::django
}

node default {
  notify { "Для вузла ${trusted['certname']} роль не визначено": }
}

node /monitor/ {
  include role::monitoring
}
