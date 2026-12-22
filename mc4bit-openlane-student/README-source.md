# mc4bit: 4-bit multi-cycle processor, organized for OpenLane

Source: github.com/yashi-here/4bit-multicycle-processor (RTL unchanged except `cpu_top.v`, see below).

## Layout
```
mc4bit/
├── config.json     starter OpenLane config (top = cpu_top, 10 ns clock)
├── src/            synthesizable RTL, flat, one module per file
│   ├── cpu_top.v   top (CHANGED, see below)
│   ├── pc.v  rom.v  decoder.v  fsm.v  ram.v  reg_alu.v  fulladder.v  fulladder4.v
└── tb/             simulation only, never in src/
    ├── tb_check.v  self-checking top-level test (ADDED): prints PASS/FAIL
    └── your original six testbenches
```

## The one change: debug outputs on cpu_top
The original `cpu_top` has only `clk` and `reset`, with no outputs. In a synthesis flow, logic that
drives no output is deleted: Yosys reduced the original top to 11 cells. `cpu_top.v` now has three
extra 4-bit outputs, `pc_dbg`, `alu_dbg` and `mem_dbg`. Nothing else in the design changed.
Your original testbenches still compile, because they connect ports by name.

## Checks already done
- iverilog + `tb/tb_check.v`: the 12 instructions give MEM[5] = 0, 1, 2, 4, 7, 6, 7, 5, 1, 14, 12, 6 as expected: PASS 12/12.
- Yosys generic synthesis (top `cpu_top`): hierarchy complete, 214 cells, 30 flip-flops, no warnings.

## Things to know
- **Very small design.** Every ROM instruction uses address 5, and the hold instruction uses address 0, so
  synthesis shrinks the 16x4 RAM to two words. Expect roughly 200 cells and a layout of well under
  100 um on a side. Runs should take seconds to a couple of minutes.
- **Tiny die risk.** If OpenLane's PDN step fails because the die is smaller than the default power-strap
  pitch, enlarge the die or lower `FP_PDN_VPITCH` / `FP_PDN_HPITCH` (check the exact variable names in
  your OpenLane version's docs).
- **`ram.v` has an `initial` zeroing loop.** It synthesized fine in generic Yosys. If OpenLane's synthesis
  step complains about init values, wrap it in `` `ifndef SYNTHESIS ``.
- **Testbench note:** `tb_cpu.v` and `tb_final.v` both define `module tb_final`, so don't compile them together. They end in
  `$stop`, which pauses in iverilog, so use `tb_check.v` (it uses `$finish`) when running from the command line.
- Starting clock is 10 ns. Tighten it later (for example 6, 5, 4 ns) to find where setup slack goes negative.

## Run
Copy this folder to `OpenLane/designs/mc4bit/`, then inside the Docker shell:
`./flow.tcl -design mc4bit -tag run1`
