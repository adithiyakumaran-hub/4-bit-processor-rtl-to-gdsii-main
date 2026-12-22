# OpenLane Configuration & Constraints

The active OpenLane project configuration lives in [`mc4bit-openlane-student/config.json`](../mc4bit-openlane-student/config.json) so that `"VERILOG_FILES": "dir::src/*.v"` continues to resolve directly inside the OpenLane Docker container (`/design`) without modifying or breaking the existing setup.

## Key Configuration (`mc4bit-openlane-student/config.json`)

| Parameter | Value | Description |
|---|---|---|
| `DESIGN_NAME` | `cpu_top` | Top-level processor module |
| `VERILOG_FILES` | `dir::src/*.v` | Synthesizable Verilog RTL sources |
| `CLOCK_PORT` | `clk` | Primary clock input |
| `CLOCK_PERIOD` | `20.0` | Target clock period (`20.0 ns`, `50 MHz` provisional target) |
| `CLOCK_NET` | `clk` | Clock net name |
| `PDK` | `sky130A` | SkyWater 130nm PDK |
| `STD_CELL_LIBRARY` | `sky130_fd_sc_hd` | High-density standard-cell library |
| `FP_CORE_UTIL` | `30` | Target floorplan core utilization (`30%`) |
| `PL_TARGET_DENSITY` | `0.45` | Global placement target density |
| `RUN_CTS` | `true` | Enable Clock Tree Synthesis |
| `RUN_ANTENNA_REPAIR` | `true` | Enable routing antenna repair |
| `DIODE_INSERTION_STRATEGY` | `3` | Enables `GRT_REPAIR_ANTENNAS = 1` |

## Archived Run Provenance & Constraints

- [`OPENLANE_COMMIT`](OPENLANE_COMMIT): `OpenLane ff5509f65b17bfa4068d5336495ab1718987ff69`
- [`PDK_SOURCES`](PDK_SOURCES): `open_pdks 0fe599b2afb6708d281543108caf8310912f54af`
- [`Constraints/synthesis.sdc`](Constraints/synthesis.sdc): Initial driving cell (`sky130_fd_sc_hd__inv_2`) and pin load (`33.442`) constraints
- [`Constraints/cpu_top.sdc`](Constraints/cpu_top.sdc): Full propagated SDC constraints generated during OpenLane run `mc4bit_demo_01` (`20.0 ns` clock, `0.15 ns` transition, `0.25 ns` uncertainty, `4.0 ns` I/O delays, `0.95`/`1.05` derates)
