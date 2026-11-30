#!/bin/bash
set -e

ip route replace default via 10.80.4.157 dev eth0
ip route replace 10.80.4.88/29 via 10.80.4.162 dev eth2

sysctl -w net.ipv4.ip_forward=1