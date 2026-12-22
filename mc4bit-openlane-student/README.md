# 4-bit multi-cycle processor: OpenLane / SKY130A starter

This is the student starter project for the backend RTL-to-GDSII session. It includes the processor RTL, testbenches and OpenLane 1 configuration. The PDK and Docker image are downloaded separately using the [student setup guide](../mc4bit_student_setup_guide.md). That guide keeps the project and PDK in Ubuntu's WSL2 home folder, stored on C: by default and visible from Windows at `\\wsl.localhost\Ubuntu-22.04\home\<UbuntuName>`.

## Design summary

- Top module: `cpu_top`
- PDK: `sky130A`; standard-cell library: `sky130_fd_sc_hd`
- Clock port: `clk`; provisional clock target: 20 ns (50 MHz)
- Synthesis input glob: `src/*.v`; testbenches are in `tb/`

The FSM in `src/fsm.v` defines six states: `INIT`, `FETCH`, `WAIT_RD`, `EXECUTE`, `WAIT_ALU`, and `STORE`. Each instruction uses the five-state repeating sequence `FETCH → WAIT_RD → EXECUTE → WAIT_ALU → STORE`; `INIT` is for reset/initialization and is not repeated per instruction. The 3-bit state register has eight possible encodings, but the default branch is recovery behavior, not an additional named state.

The 20 ns clock is a starting constraint for learning and initial timing reports, not a measured maximum frequency. The self-checking `tb/tb_check.v` testbench checks 12 expected values written by the processor.

Keep testbench files outside `src/` so the synthesis source glob does not include them. Do not commit or distribute `runs/` as part of this small starter archive; each student run creates its own reports and results.

## Guides

- [Student pre-session setup guide](../mc4bit_student_setup_guide.md)
- [Source provenance notes](README-source.md)
