#!/bin/bash
set -e

ip route replace default via 10.80.4.145 dev eth0
ip route replace 10.80.3.192/27 via 10.80.4.126 dev eth2
ip route replace 10.80.4.72/29 via 10.80.4.154 dev eth3

sysctl -w net.ipv4.ip_forward=1