#!/usr/bin/env bash
# Симуляція тестбенча в Icarus Verilog
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
iverilog -g2012 -Wall -o build/sim.vvp tb/tb_uart.v rtl/uart_tx.v rtl/uart_rx.v rtl/uart_top.v
cd build && vvp sim.vvp | tee sim.log
grep -q "ALL TESTS PASSED" sim.log
