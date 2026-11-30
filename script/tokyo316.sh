#!/bin/bash

iptables -N TOKYO16 2>/dev/null || true
iptables -F TOKYO16

# Catat percobaan akses ke port yang dilarang
iptables -A TOKYO16 -p tcp \
  -m multiport --dports 22,23,3306 \
  -j LOG --log-prefix "SCAN-NERV: " --log-level 4

# Tolak koneksi dengan TCP reset
iptables -A TOKYO16 -p tcp \
  -m multiport --dports 22,23,3306 \
  -j REJECT --reject-with tcp-reset

# Koneksi ke port lainnya tetap berjalan
iptables -A TOKYO16 -j RETURN

# Terapkan hanya untuk koneksi dari Dummy-Plug
iptables -C INPUT -s 10.80.4.51 -j TOKYO16 2>/dev/null ||
iptables -I INPUT 1 -s 10.80.4.51 -j TOKYO16