#!/bin/bash

# Aktifkan IP forwarding
sysctl -w net.ipv4.ip_forward=1

# DNAT: Casper -> Zeruel dialihkan ke Pen-Pen
iptables -t nat -C PREROUTING \
  -i eth1 -s 10.80.4.58 -d 10.80.4.82 \
  -p tcp -j DNAT --to-destination 10.80.3.194 2>/dev/null || \
iptables -t nat -A PREROUTING \
  -i eth1 -s 10.80.4.58 -d 10.80.4.82 \
  -p tcp -j DNAT --to-destination 10.80.3.194

# SNAT: paksa balasan kembali melalui Fuyutsuki
iptables -t nat -C POSTROUTING \
  -o eth2 -s 10.80.4.58 -d 10.80.3.194 \
  -p tcp -j SNAT --to-source 10.80.4.125 2>/dev/null || \
iptables -t nat -A POSTROUTING \
  -o eth2 -s 10.80.4.58 -d 10.80.3.194 \
  -p tcp -j SNAT --to-source 10.80.4.125