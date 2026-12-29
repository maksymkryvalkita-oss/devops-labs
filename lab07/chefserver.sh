#!/bin/bash
# chefserver.sh — сервер Chef API на базі chef-zero (з Cinc Workstation), дані — з /srv/chef-repo
set -e

# Репозиторій Chef на сервері: сюди копіюються cookbooks
mkdir -p /srv/chef-repo
rm -rf /srv/chef-repo/cookbooks
cp -r /tmp/cookbooks /srv/chef-repo/cookbooks
# Клієнт-валідатор, від імені якого нові вузли реєструються на сервері
mkdir -p /srv/chef-repo/clients /srv/chef-repo/nodes
echo '{"name": "chef-validator", "validator": true}' > /srv/chef-repo/clients/chef-validator.json

# Команда knife serve в останній Cinc Workstation падає на зламаному плагіні,
# тому запускаємо той самий chef-zero з тим самим сховищем (ChefFS) невеликим Ruby-скриптом
cat > /usr/local/bin/chef-zero-server.rb <<'RUBY'
require "chef"
require "chef/local_mode"
Chef::Config[:chef_repo_path] = "/srv/chef-repo"
Chef::Config[:repo_mode] = "everything"
Chef::Config[:listen] = true
Chef::Config[:chef_zero][:enabled] = true
Chef::Config[:chef_zero][:host] = "0.0.0.0"
Chef::Config[:chef_zero][:port] = 8889
Chef::LocalMode.setup_server_connectivity
puts "chef-zero слухає #{Chef::Config[:chef_server_url]}"
sleep
RUBY

# Сервер як systemd-сервіс: слухає 0.0.0.0:8889 і віддає cookbooks з /srv/chef-repo
cat > /etc/systemd/system/chef-zero.service <<'UNIT'
[Unit]
Description=Chef Infra Server API (chef-zero)
After=network.target

[Service]
WorkingDirectory=/srv/chef-repo
ExecStart=/opt/cinc-workstation/embedded/bin/ruby /usr/local/bin/chef-zero-server.rb
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable chef-zero
systemctl restart chef-zero
sleep 8
systemctl --no-pager status chef-zero | head -n 5
curl -s -H "Accept: application/json" http://127.0.0.1:8889/cookbooks && echo
