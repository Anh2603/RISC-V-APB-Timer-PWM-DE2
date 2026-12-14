#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
for bench in tb_pwm tb_fade; do
    iverilog -g2012 -s "$bench" -o "sim/$bench.vvp" board/*.v rtl/*.v rtl/topic05/*.v "sim/$bench.sv"
    vvp "sim/$bench.vvp" | tee "sim/$bench.log"
done
