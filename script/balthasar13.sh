#!/bin/bash

# Membuat chain khusus agar aturan mudah dikelola
iptables -N BALTHASAR13 2>/dev/null || true
iptables -F BALTHASAR13

# Hanya Casper dan Pilot yang boleh mengakses port 5000 dan 5001
for IP in \
    10.80.4.58 \
    10.80.4.66 \
    10.80.4.67 \
    10.80.4.68 \
    10.80.3.130
do
    iptables -A BALTHASAR13 -p tcp -s "$IP" \
        -m multiport --dports 5000,5001 -j ACCEPT
done

# Sumber lain langsung ditolak dengan TCP reset
iptables -A BALTHASAR13 -p tcp \
    -m multiport --dports 5000,5001 \
    -j REJECT --reject-with tcp-reset

# Traffic selain port tersebut tidak diubah
iptables -A BALTHASAR13 -j RETURN

# Pastikan chain dipanggil satu kali dari INPUT
iptables -C INPUT -j BALTHASAR13 2>/dev/null || \
iptables -I INPUT 1 -j BALTHASAR13
