#!/bin/bash

# Aktifkan IP forwarding
sysctl -w net.ipv4.ip_forward=1

# Buat chain khusus nomor 18
iptables -N SHIGERU18 2>/dev/null || true
iptables -F SHIGERU18

# Izinkan paket balasan dari koneksi yang dimulai dari dalam
iptables -A SHIGERU18 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Izinkan ping dari jaringan Terminal
iptables -A SHIGERU18 -s 10.80.4.56/29 -p icmp --icmp-type echo-request -j ACCEPT

# Tolak koneksi baru dari arah Gendo
iptables -A SHIGERU18 -j REJECT

# Izinkan Monolith memulai koneksi keluar menuju Gendo
iptables -C FORWARD -i eth1 -o eth0 -j ACCEPT 2>/dev/null || \
iptables -A FORWARD -i eth1 -o eth0 -j ACCEPT

# Izinkan Radar memulai koneksi keluar menuju Gendo
iptables -C FORWARD -i eth2 -o eth0 -j ACCEPT 2>/dev/null || \
iptables -A FORWARD -i eth2 -o eth0 -j ACCEPT

# Terapkan pembatasan untuk seluruh paket yang masuk dari arah Gendo
iptables -C FORWARD -i eth0 -j SHIGERU18 2>/dev/null || \
iptables -I FORWARD 1 -i eth0 -j SHIGERU18

echo "Konfigurasi Firewall Nomor 18 berhasil diterapkan."