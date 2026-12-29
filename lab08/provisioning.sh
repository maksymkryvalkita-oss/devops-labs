#!/bin/bash
# provisioning.sh <certname> — встановлює OpenVox (відкритий форк Puppet) і застосовує маніфести
set -e
CERTNAME=$1

if [ ! -x /opt/puppetlabs/bin/puppet ]; then
    echo "=== Встановлення OpenVox"
    apt-get update -qq
    apt-get install -y -qq wget
    wget -q https://apt.voxpupuli.org/openvox8-release-debian12.deb -O /tmp/openvox8-release.deb
    dpkg -i /tmp/openvox8-release.deb
    apt-get update -qq
    apt-get install -y -qq openvox-agent
fi

echo "=== $(/opt/puppetlabs/bin/puppet --version): застосування конфігурації для вузла $CERTNAME"
/opt/puppetlabs/bin/puppet apply --certname "$CERTNAME" \
    --modulepath /tmp/puppet/modules /tmp/puppet/manifests/site.pp
