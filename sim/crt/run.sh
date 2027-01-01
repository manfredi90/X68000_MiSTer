#!/bin/sh
# CRT width and position: every video mode at every width, with a model of the PLL. Line and frame
# must keep their duration, the picture its pixels. Argument "pos": position too, with full frames.
cd "$(dirname "$0")"
V=../../rtl/VIDEO
verilator --binary --timing -O3 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-INITIALDLY -Wno-BLKANDNBLK \
	--timescale 1ps/1fs --top-module tb -o sim tb.sv models.sv $V/x68k_native_crtc.sv $V/mister_sync.sv $V/x68k_video_width.sv \
	$V/x68k_video_window.sv $V/x68k_video_cdc.sv $V/x68k_video_clock.sv $V/crt_pos.sv > build.log 2>&1 || { cat build.log; exit 1; }
rc=0
for c in 0 1 2 3 4 5 6 7 8 9 10 14; do
	if [ "$1" = pos ]; then ./obj_dir/sim +c=$c +pos $2; else ./obj_dir/sim +c=$c +corto; fi | tee out.log
	grep -q "^ERRORI 0" out.log || rc=1
done
exit $rc
