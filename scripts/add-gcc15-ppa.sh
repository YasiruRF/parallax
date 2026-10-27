#!/usr/bin/env bash
# Root: add the Ubuntu Toolchain PPA by hand (add-apt-repository can hang on its keyserver lookup) and install gcc 15.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
FP=C8EC952E2A0E1FBDC5090F6A2C277A0A352154E5
curl -fsS -m 30 "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x$FP" | gpg --dearmor -o /usr/share/keyrings/ubuntu-toolchain-r.gpg
echo "deb [signed-by=/usr/share/keyrings/ubuntu-toolchain-r.gpg] https://ppa.launchpadcontent.net/ubuntu-toolchain-r/test/ubuntu noble main" > /etc/apt/sources.list.d/ubuntu-toolchain-r-test.list
apt-get update
apt-get install -y gcc-15 g++-15
g++-15 --version | head -1
