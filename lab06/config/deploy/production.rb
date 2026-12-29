# config/deploy/production.rb — сервер production (Vagrant-машина 192.168.56.21)
server "192.168.56.21", user: "vagrant", roles: %w[app web db]
set :django_debug, "0"
set :ssh_options, {
  keys: [File.expand_path("../../.vagrant/machines/production/virtualbox/private_key", __dir__)],
  auth_methods: %w[publickey],
  verify_host_key: :never
}
