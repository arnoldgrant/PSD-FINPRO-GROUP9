#!/usr/bin/env bash
# Jalankan simulasi testbench dengan GHDL (opsional, selain Vivado simulator)
#   ./sim/run_ghdl.sh          -> jalankan test
#   ./sim/run_ghdl.sh wave     -> + simpan waveform ke sim/tb.ghw (buka di GTKWave)
set -e
cd "$(dirname "$0")/.."
mkdir -p build
SRC="src/puzzle_pkg.vhd src/debounce.vhd src/tick_gen.vhd src/lfsr8.vhd \
     src/seg7_decoder.vhd src/tm1637_driver.vhd src/puzzle_fsm.vhd src/top_puzzle.vhd"
${GHDL:-ghdl} -a --std=08 --workdir=build $SRC sim/tb_puzzle_fsm.vhd sim/tb_tm1637.vhd
${GHDL:-ghdl} -e --std=08 --workdir=build tb_puzzle_fsm
${GHDL:-ghdl} -e --std=08 --workdir=build tb_tm1637
${GHDL:-ghdl} -r --std=08 --workdir=build tb_tm1637
if [ "$1" = "wave" ]; then
  ghdl -r --std=08 --workdir=build tb_puzzle_fsm --wave=sim/tb.ghw
else
  ghdl -r --std=08 --workdir=build tb_puzzle_fsm
fi
