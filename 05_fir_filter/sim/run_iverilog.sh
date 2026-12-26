#!/usr/bin/env bash
# Vivado olmadan (Icarus Verilog ile) simulasyon: ./sim/run_iverilog.sh
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
iverilog -g2005 -I "$ROOT/rtl" -o "$ROOT/sim/sim.out" \
    "$ROOT/tb/tb_fir.v" "$ROOT/rtl/fir_direct.v" "$ROOT/rtl/fir_transposed.v"
cd "$ROOT/data" && vvp "$ROOT/sim/sim.out"
