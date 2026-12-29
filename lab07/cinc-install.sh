#!/bin/bash
# cinc-install.sh [продукт] — встановлення Cinc з перевіркою контрольної суми SHA256
set -e
PRODUCT=${1:-cinc}
dpkg -s "$PRODUCT" >/dev/null 2>&1 && { echo "$PRODUCT вже встановлено"; exit 0; }
. /etc/os-release
apt-get update -qq
apt-get install -y -qq curl ca-certificates
VER=""; [ "$PRODUCT" = cinc ] && VER="&v=18"
META=$(curl -fsSL "https://omnitruck.cinc.sh/stable/$PRODUCT/metadata?p=$ID&pv=$VERSION_ID&m=x86_64$VER")
URL=$(echo "$META" | awk '$1=="url"{print $2}')
SHA=$(echo "$META" | awk '$1=="sha256"{print $2}')
echo "=== $URL"
# В образі бракує кореневого сертифіката packages.cinc.sh, тому цілісність перевіряємо за SHA256 з omnitruck
curl -fsSL "$URL" -o /tmp/$PRODUCT.deb || curl -fsSLk "$URL" -o /tmp/$PRODUCT.deb
echo "$SHA  /tmp/$PRODUCT.deb" | sha256sum -c -
dpkg -i /tmp/$PRODUCT.deb
