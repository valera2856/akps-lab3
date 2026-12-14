#!/usr/bin/env bash
# Синтез (Yosys) і розміщення/трасування + часовий аналіз (nextpnr) для Lattice iCE40HX1K
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
yosys -q -l build/yosys.log -p "read_verilog rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v; synth_ice40 -top uart_top -json build/uart.json; stat"
nextpnr-ice40 --hx1k --package tq144 --json build/uart.json --pcf-allow-unconstrained --freq 12 --asc build/uart.asc -l build/nextpnr.log
grep -A6 "Device utilisation" build/nextpnr.log
grep "Max frequency" build/nextpnr.log | tail -1
