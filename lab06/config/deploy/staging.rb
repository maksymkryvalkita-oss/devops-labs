# config/deploy/staging.rb — сервер staging (Vagrant-машина 192.168.56.22)
server "192.168.56.22", user: "vagrant", roles: %w[app web db]
set :django_debug, "1"   # на staging вмикаємо режим налагодження
set :ssh_options, {
  keys: [File.expand_path("../../.vagrant/machines/staging/virtualbox/private_key", __dir__)],
  auth_methods: %w[publickey],
  verify_host_key: :never
}
