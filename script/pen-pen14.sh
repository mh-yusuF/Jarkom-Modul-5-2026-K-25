#!/bin/bash

# Jadwal dalam UTC (WIB - 7 jam)
PILOT_START="01:00:00"
PILOT_STOP="09:00:00"
PILOT_DAYS="Mon,Tue,Wed,Thu,Fri"

STAF_START="10:00:00"
STAF_STOP="16:00:00"

# Buat chain khusus
iptables -N PENPEN14 2>/dev/null || true
iptables -F PENPEN14

# 1. Dummy System: selalu ditolak
iptables -A PENPEN14 -s 10.80.4.50 -j REJECT
iptables -A PENPEN14 -s 10.80.4.51 -j REJECT

# 2. Pilot: Senin-Jumat, 08.00-16.00 WIB
iptables -A PENPEN14 -s 10.80.4.64/29 \
  -m time --utc --weekdays "$PILOT_DAYS" \
  --timestart "$PILOT_START" --timestop "$PILOT_STOP" \
  -j ACCEPT

iptables -A PENPEN14 -s 10.80.4.64/29 -j REJECT

# 3. Staf Geofront: setiap hari, 17.00-23.00 WIB
iptables -A PENPEN14 -s 10.80.4.72/29 \
  -m time --utc \
  --timestart "$STAF_START" --timestop "$STAF_STOP" \
  -j ACCEPT

iptables -A PENPEN14 -s 10.80.4.72/29 -j REJECT

# 4. Kelompok lainnya: bebas
iptables -A PENPEN14 -j ACCEPT

# Terapkan pada ping masuk dan TCP port 80
iptables -C INPUT -p icmp --icmp-type echo-request -j PENPEN14 2>/dev/null ||
iptables -I INPUT 1 -p icmp --icmp-type echo-request -j PENPEN14

iptables -C INPUT -p tcp --dport 80 -j PENPEN14 2>/dev/null ||
iptables -I INPUT 1 -p tcp --dport 80 -j PENPEN14