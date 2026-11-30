#!/bin/bash
set -e

ip route replace default via 10.80.3.193 dev eth0