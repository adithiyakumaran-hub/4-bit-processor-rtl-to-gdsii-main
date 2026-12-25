# 4-Bit Processor Design and Physical Implementation
### RTL-to-GDSII using OpenLane and SKY130A

![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![OpenLane](https://img.shields.io/badge/ASIC-OpenLane-orange)
![PDK](https://img.shields.io/badge/PDK-SKY130A-green)
![RTL Verification](https://img.shields.io/badge/RTL%20Tests-12%2F12%20PASS-brightgreen)
![Magic DRC](https://img.shields.io/badge/Magic%20DRC-0%20Violations-brightgreen)
![LVS](https://img.shields.io/badge/Netgen%20LVS-LEF%20Mode%20%7C%200%20Mismatches-blue)

An end-to-end digital ASIC implementation of a **4-bit multi-cycle processor (`cpu_top`)** taken from synthesizable Verilog RTL through functional verification, logic synthesis, floorplanning, power planning, placement, clock tree synthesis, routing, parasitic extraction, static timing analysis, physical signoff, and final **GDSII** layout visualization on the **SkyWater 130nm (`sky130A`)** open-source PDK.

---
### Project Highlights

| Feature | Implementation |
|---|---|
| Architecture | 4-bit Multi-cycle Processor |
| HDL | Verilog |
| RTL Verification | 12/12 checks passed |
| ASIC Flow | OpenLane v1.0.2 |
| Technology | SkyWater SKY130A |
| Physical Verification | Magic DRC + Netgen LEF-mode LVS |
| Final Layout | GDSII |

**Quick Navigation:** [Architecture](#3-architecture) · [RTL Verification](#5-rtl-functional-verification) · [Physical Design](#6-physical-design-implementation) · [Results](#8-results-and-analysis) · [GDSII Layout](#9-final-gdsii-layout)
## 1. Project Overview

This project demonstrates the complete **RTL-to-GDSII** backend physical design flow using open-source EDA tools:

1. **Pre-Synthesis RTL Simulation:** Verified the 12-instruction built-in program using Icarus Verilog (`12/12` checks passing).
2. **ASIC Implementation (`OpenLane v1.0.2`):** Compiled `cpu_top` with `sky130_fd_sc_hd` standard cells under a `20.0 ns` (`50 MHz`) provisional clock constraint.
3. **Physical Verification & Layout Inspection:** Confirmed zero Magic full-layout DRC violations, zero Netgen LEF-mode LVS mismatches, zero OpenROAD antenna violations, positive setup/hold slack across min/max/nominal extracted corners, and inspected [`GDSII/cpu_top.gds`](GDSII/cpu_top.gds) in **KLayout `0.30.13`**.

> **Presentation Deck:** The accompanying conceptual walkthrough slides are included at [`Documentation/Physical_Design_in_VLSI_Presentation.pdf`](Documentation/Physical_Design_in_VLSI_Presentation.pdf).

---

## 2. Repository Structure

The original runnable OpenLane project folder (`mc4bit-openlane-student/`) is preserved intact so [`config.json`](mc4bit-openlane-student/config.json) (`"VERILOG_FILES": "dir::src/*.v"`) remains directly executable without breaking relative paths.

```text
.
├── README.md
├── LICENSE
├── .gitignore
├── README_FIRST.md                          # Original starter pack note
├── mc4bit_student_setup_guide.md            # Pre-session Windows/WSL2/Docker/PDK setup guide
│
├── mc4bit-openlane-student/                 # Runnable OpenLane project (/design mount)
│   ├── config.json                          # OpenLane configuration (cpu_top, 20.0 ns, sky130A)
│   ├── src/                                 # Synthesizable Verilog RTL (9 modules)
│   │   ├── cpu_top.v                        # Top-level processor module
│   │   ├── pc.v                             # 4-bit Program Counter
│   │   ├── rom.v                            # 16x12-bit instruction ROM (12 instructions + HOLD)
│   │   ├── decoder.v                        # 12-bit instruction field slicer
│   │   ├── fsm.v                            # 6-state control unit + alu_result_reg
│   │   ├── ram.v                            # 16x4-bit synchronous RAM
│   │   ├── reg_alu.v                        # Registered 4-bit ALU (16 opcodes)
│   │   ├── fulladder4.v                     # 4-bit ripple-carry adder
│   │   └── fulladder.v                      # 1-bit full adder
│   └── tb/                                  # Simulation-only Verilog testbenches
│       ├── tb_check.v                       # Self-checking 12-instruction verification testbench
│       └── tb_*.v                           # Unit & integration testbenches
│
├── OpenLane/                                # Pinned tool provenance & SDC timing constraints
│   ├── README.md
│   ├── OPENLANE_COMMIT
│   ├── PDK_SOURCES
│   └── Constraints/
│       ├── synthesis.sdc
│       └── cpu_top.sdc
│
├── Physical_Design/                         # Curated reports & logs from run mc4bit_demo_01
│   ├── Synthesis/
│   ├── Floorplanning/
│   ├── Placement/
│   ├── CTS/
│   ├── Routing/
│   └── Signoff/
│
├── GDSII/
│   ├── cpu_top.gds                          # Final streamed-out GDSII layout (945 KB)
│   ├── cpu_top.lef                          # Signoff LEF abstract
│   └── cpu_top.lib                          # Signoff Liberty timing view
│
├── Documentation/
│   ├── Architecture.md
│   ├── Implementation_Flow.md
│   ├── Results.md
│   └── Physical_Design_in_VLSI_Presentation.pdf
│
└── Screenshots/
    ├── klayout_cpu_top_sky130A.jpg          # KLayout view with SKY130A named layers
    └── klayout_cpu_top_numeric_layers.jpg   # Initial KLayout view (numeric GDS layer IDs)
```

---

## 3. Architecture

The top module [`cpu_top`](mc4bit-openlane-student/src/cpu_top.v) integrates six functional blocks driven by `clk` and asynchronous active-high `reset`, exposing three 4-bit debug output ports (`pc_dbg`, `alu_dbg`, `mem_dbg`) so logic remains observable during synthesis:

```mermaid
flowchart LR
    CLK["clk / reset"] --> PC["u_pc (pc.v)\n4-bit PC"]
    PC -->|"pc_out[3:0]"| ROM["u_rom (rom.v)\n16x12 Program ROM"]
    PC -->|"pc_dbg[3:0]"| OUT_PC(["pc_dbg[3:0]"])
    ROM -->|"instr[11:0]"| DEC["u_dec (decoder.v)\nopcode, op1, op2"]
    DEC -->|"opcode, op1, op2"| FSM["u_fsm (fsm.v)\n6-State FSM + alu_result_reg"]
    FSM -->|"pc_en"| PC
    FSM -->|"mem_rd, mem_wr\nmem_addr, mem_wdata"| RAM["u_ram (ram.v)\n16x4 Sync RAM"]
    RAM -->|"mem_rdata[3:0]"| FSM
    RAM -->|"mem_dbg[3:0]"| OUT_MEM(["mem_dbg[3:0]"])
    FSM -->|"alu_a, alu_b, alu_sel"| ALU["u_alu (reg_alu.v)\nRegistered 4-bit ALU"]
    ALU -->|"alu_out[3:0]"| FSM
    ALU -->|"alu_dbg[3:0]"| OUT_ALU(["alu_dbg[3:0]"])
```

- **Program Counter (`pc.v`):** 4-bit up-counter incremented on `posedge clk` when `pc_en` is asserted in `STORE`.
- **Instruction ROM (`rom.v`):** Combinational 16 × 12-bit memory executing a 12-instruction arithmetic/logic sequence on `MEM[5]` (`PASS`, `INC`, `ADD`, `SUB`, `OR`, `XOR`, `AND`, `NOT`, `SHL`, `SHR`) followed by `HOLD`.
- **Decoder (`decoder.v`):** Extracts `opcode = instr[11:8]`, `op1 = instr[7:4]` (RAM address), and `op2 = instr[3:0]` (4-bit immediate).
- **Control Unit (`fsm.v`):** 6-state FSM (`INIT` → `FETCH` → `WAIT_RD` → `EXECUTE` → `WAIT_ALU` → `STORE` → `FETCH`) with an internal `alu_result_reg` captured in `WAIT_ALU`.
- **Data Memory (`ram.v`):** 16 × 4-bit synchronous single-port RAM (`csn = ~(mem_rd | mem_wr)`, `rwn = mem_rd`). Because only `MEM[5]` (and `MEM[0]` in hold) is referenced by the ROM, Yosys compiles active storage into standard-cell flip-flops (`0` SRAM memory bits).
- **ALU (`reg_alu.v`, `fulladder4.v`, `fulladder.v`):** Registered 4-bit ALU supporting 16 `sel` encodings via a shared 4-bit ripple-carry adder (`fulladder4`) plus bitwise/shift logic.

> Full module, opcode, and FSM details are documented in [`Documentation/Architecture.md`](Documentation/Architecture.md).

---

## 4. Technology Stack

| Category | Tool / Technology | Version / Revision |
|---|---|---|
| Hardware Description Language | Verilog HDL | IEEE 1364 / `-g2012` simulation |
| RTL Simulator | Icarus Verilog (`iverilog` / `vvp`) | `12.0` |
| Host & Linux Environment | Windows 11 + WSL2 (`Ubuntu-24.04`) | WSL2 |
| Containerization | Docker Desktop (`wsl2` backend) | `4.100.1` |
| RTL-to-GDSII Flow | OpenLane | `v1.0.2` (`ff5509f65b17bfa4068d5336495ab1718987ff69`) |
| Process Design Kit | SkyWater `sky130A` (via `ciel v3.3.0`) | `open_pdks 0fe599b2afb6708d281543108caf8310912f54af` |
| Standard-Cell Library | `sky130_fd_sc_hd` | High-density 130nm cells |
| Place & Route / STA / ARC | OpenROAD / OpenSTA / OpenRCX | Bundled in OpenLane `v1.0.2` |
| Synthesis | Yosys + ABC | Bundled in OpenLane `v1.0.2` |
| GDSII / DRC / Extraction | Magic VLSI | `8.3 rev 413` |
| LVS | Netgen | Bundled in OpenLane `v1.0.2` |
| Layout Viewer | KLayout | `0.30.13` |

---

## 5. RTL Functional Verification

Pre-synthesis verification was run with the self-checking testbench [`mc4bit-openlane-student/tb/tb_check.v`](mc4bit-openlane-student/tb/tb_check.v):

```bash
cd ~/mc4bit-openlane-student
iverilog -g2012 -s tb_check -o /tmp/mc4bit_tb src/*.v tb/tb_check.v
vvp /tmp/mc4bit_tb
```

**Observed Output:**
- Verified `MEM[5]` after each instruction's `STORE` state (`3'b101`) matches the expected 12-step sequence: `0, 1, 2, 4, 7, 6, 7, 5, 1, 14, 12, 6`.
- Final status: **`TB_CHECK PASS: 12/12 instructions correct`**.

---

## 6. Physical Design Implementation

Executed interactively in OpenLane `v1.0.2` under tag `mc4bit_demo_01` using [`mc4bit-openlane-student/config.json`](mc4bit-openlane-student/config.json):

1. **Synthesis (`run_synthesis`):** Yosys/ABC mapped `cpu_top` into **`180`** `sky130_fd_sc_hd` cells (`0` inferred memory bits) with an initial cell area of **`1866.7904 µm²`**.
2. **Floorplanning & PDN (`run_floorplan`):** Defined a **`78.66 × 78.88 µm`** core inside an **`89.925 × 100.645 µm`** die (`FP_CORE_UTIL = 30`), placed I/O pins, inserted `58` endcaps and `77` tapcells, and built the scaled `VPWR`/`VGND` power grid (`603` nodes each, all connected).
3. **Global & Detailed Placement (`run_placement`):** Placed standard cells, inserted `1` input, `12` output, and `2` internal buffers, resized `155` instances, and legalized rows (`HPWL = 3448.6 µm`).
4. **Clock Tree Synthesis (`run_cts`):** Built a single-root clock tree (`clk`) to `27` sequential sinks using `3` clock buffers across `3` clock subnets (`HPWL = 3550.7 µm`).
5. **Global & Detailed Routing (`run_routing`):** Inserted `467` filler cells, resized `15` instances, and routed `200` nets across `met1`–`met4` (`4285 µm` total signal wire, `1297` vias) with **`No DRC violations after detailed routing.`**.
6. **Parasitic Extraction & STA (`run_parasitics_sta`):** Extracted `min`, `max`, and `nom` SPEF corners via OpenRCX and ran multi-corner OpenSTA against [`OpenLane/Constraints/cpu_top.sdc`](OpenLane/Constraints/cpu_top.sdc).
7. **GDSII Generation (`run_magic`):** Streamed out [`GDSII/cpu_top.gds`](GDSII/cpu_top.gds) (`945 KB`) plus `.lef` and `.lib` views.

> Step-by-step commands and tool details are in [`Documentation/Implementation_Flow.md`](Documentation/Implementation_Flow.md).

---

## 7. Physical Verification

- **Design Rule Check (Magic `drc(full)` on `sky130A`):** [`drc.rpt`](Physical_Design/Signoff/drc.rpt) and [`33-drc.log`](Physical_Design/Signoff/33-drc.log) confirm **`No errors found.`** (`COUNT: 0`).
- **Layout Versus Schematic (Netgen LEF-mode LVS):** [`36-cpu_top.lvs.rpt`](Physical_Design/Signoff/36-cpu_top.lvs.rpt) and [`36-lvs.lef.log`](Physical_Design/Signoff/36-lvs.lef.log) confirm **`Circuits match uniquely.`** (`206` devices and `202` nets on both sides; `Total errors = 0`). *(Note: executed in **LEF mode** from Magic LEF-based SPICE export — cell-level comparison rather than transistor-level GDS extraction.)*
- **Antenna Verification (OpenROAD ARC):** [`37-arc.log`](Physical_Design/Signoff/37-arc.log) and empty violator reports confirm **`Found 0 net violations.`** and **`Found 0 pin violations.`**.

---

## 8. Results and Analysis

> **Area Distinction:** Synthesis area (`1866.7904 µm²`) reflects initial unbuffered logic cells only; placement (`1934 µm²`), CTS (`2009 µm²`), and routing (`2041 µm²`) areas reflect the growing design cell area after I/O buffering, sizing, and clock-tree insertion inside the fixed `6204.70 µm²` core.

| Metric | Observed Value | Source |
|---|---|---|
| **Synthesized Cell Count** | `180` standard cells (`0` memory bits) | [`1-synthesis.AREA_0.stat.rpt`](Physical_Design/Synthesis/1-synthesis.AREA_0.stat.rpt) |
| **Synthesis Cell Area** | `1866.7904 µm²` | [`1-synthesis.AREA_0.stat.rpt`](Physical_Design/Synthesis/1-synthesis.AREA_0.stat.rpt) |
| **Floorplan Core Area** | `78.66 × 78.88 µm` (`6204.70 µm²`) | [`3-initial_fp_core_area.rpt`](Physical_Design/Floorplanning/3-initial_fp_core_area.rpt) |
| **Floorplan Die Area** | `89.925 × 100.645 µm` (`9050.50 µm²`) | [`3-initial_fp_die_area.rpt`](Physical_Design/Floorplanning/3-initial_fp_die_area.rpt) |
| **Post-Placement Design Area / Utilization** | `1934 µm²` / `31%` | [`11-dpl_sta.log`](Physical_Design/Placement/11-dpl_sta.log) |
| **Post-CTS Design Area / Utilization** | `2009 µm²` / `32%` | [`13-cts_sta.log`](Physical_Design/CTS/13-cts_sta.log) |
| **Final Routed Design Area / Utilization** | `2041 µm²` / `33%` | [`20-grt_sta.log`](Physical_Design/Routing/20-grt_sta.log) |
| **Detailed Route Signal Wire / Vias** | `4285 µm` (`200` nets) / `1297` vias | [`22-detailed.log`](Physical_Design/Routing/22-detailed.log) |
| **Post-Route Timing (`min` corner)** | Setup `13.54 ns` / Hold `0.07 ns` (`TNS/WNS 0.00`) | [`25-rcx_mcsta.min.log`](Physical_Design/Signoff/25-rcx_mcsta.min.log) |
| **Post-Route Timing (`max` corner)** | Setup `13.48 ns` / Hold `0.08 ns` (`TNS/WNS 0.00`) | [`27-rcx_mcsta.max.log`](Physical_Design/Signoff/27-rcx_mcsta.max.log) |
| **Post-Route Timing (`nom` corner)** | Setup `14.53 ns` / Hold `0.27 ns` (Skew `0.03 ns`, `TNS/WNS 0.00`) | [`30-rcx_sta.log`](Physical_Design/Signoff/30-rcx_sta.log) |
| **Magic Full DRC** | `COUNT: 0` (`No errors found.`) | [`drc.rpt`](Physical_Design/Signoff/drc.rpt) |
| **Netgen LVS (LEF-mode)** | `0` mismatches (`206` devices, `202` nets) | [`36-cpu_top.lvs.rpt`](Physical_Design/Signoff/36-cpu_top.lvs.rpt) |
| **Antenna Check** | `0` net violations, `0` pin violations | [`37-arc.log`](Physical_Design/Signoff/37-arc.log) |

> **Transparency Note:** [`1-synthesis.AREA_0.chk.rpt`](Physical_Design/Synthesis/1-synthesis.AREA_0.chk.rpt) flags `12` warnings (`pc_dbg[3:0]`, `mem_dbg[3:0]`, `alu_dbg[3:0]` reported as `"used but has no driver"`), while [`cpu_top.synth.v`](Physical_Design/Synthesis/cpu_top.synth.v) shows flip-flop `.Q(...)` pins driving those ports. All slack values are against the `20.0 ns` provisional target, not a characterized $F_{\max}$. Full tables are in [`Documentation/Results.md`](Documentation/Results.md).

---

## 9. Final GDSII Layout

The final physical layout database is [`GDSII/cpu_top.gds`](GDSII/cpu_top.gds) (`945 KB`), generated by Magic from the routed powered netlist (`cpu_top.pnl.v`) and detailed-routed DEF.

### KLayout Visualization (with `sky130A.lyp` Named Layers)
![Final SKY130A GDSII Layout](Screenshots/klayout_cpu_top_sky130A.jpg)

### KLayout Initial View (Numeric GDS Layer IDs)
![Initial GDSII Layout View](Screenshots/klayout_cpu_top_numeric_layers.jpg)

In the SKY130A KLayout view above:
- The central core (`78.66 × 78.88 µm`) contains standard-cell rows populated with logic gates, clock buffers, tap/endcap cells, decaps, and filler cells.
- Broad horizontal/vertical straps across the core belong to the `met4`/`met5` power delivery grid (`VPWR`/`VGND`), while signal routes occupy `met1` (`2167 µm`), `met2` (`2014 µm`), `met3` (`82 µm`), and `met4` (`21 µm`).
- Top-level I/O pins (`clk`, `reset`, `pc_dbg[3:0]`, `alu_dbg[3:0]`, `mem_dbg[3:0]`) are placed around the die perimeter (`89.925 × 100.645 µm`).

---

## 10. Reproduction Instructions

1. **Prerequisites:** Follow [`mc4bit_student_setup_guide.md`](mc4bit_student_setup_guide.md) to install WSL2 (`Ubuntu-24.04` or `22.04`), Docker Desktop (WSL2 engine), `iverilog`, `ciel`, the pinned `sky130A` PDK (`0fe599b2afb6708d281543108caf8310912f54af`), OpenLane image `ghcr.io/the-openroad-project/openlane:ff5509f65b17bfa4068d5336495ab1718987ff69-amd64`, and KLayout.
2. **Copy Project to WSL Home:**
   ```bash
   cp -r mc4bit-openlane-student ~/mc4bit-openlane-student
   cd ~/mc4bit-openlane-student
   ```
3. **Run RTL Self-Check:**
   ```bash
   iverilog -g2012 -s tb_check -o /tmp/mc4bit_tb src/*.v tb/tb_check.v && vvp /tmp/mc4bit_tb
   ```
4. **Run OpenLane Interactive Flow:**
   ```bash
   export PDK_ROOT="$HOME/.ciel" PDK=sky130A
   docker run --rm -it \
     -v "$HOME/mc4bit-openlane-student:/design" \
     -v "$PDK_ROOT/sky130A:/pdk/sky130A:ro" \
     -e PDK_ROOT=/pdk -e PDK=sky130A \
     ghcr.io/the-openroad-project/openlane:ff5509f65b17bfa4068d5336495ab1718987ff69-amd64
   ```
   Inside the container, run `./flow.tcl -interactive` and execute the Tcl stages documented in [`Documentation/Implementation_Flow.md`](Documentation/Implementation_Flow.md).
5. **Inspect GDSII in KLayout:** Open [`GDSII/cpu_top.gds`](GDSII/cpu_top.gds) in KLayout and load `$PDK_ROOT/sky130A/libs.tech/klayout/tech/sky130A.lyp` via **File → Load Layer Properties** (press **`F`** to zoom fit, **`*`** to expand hierarchy).

---

## 11. Project Learnings

- **RTL Synthesis Observability:** Designs with no observable outputs get aggressively pruned during synthesis (`cpu_top` required `pc_dbg`, `alu_dbg`, `mem_dbg` to retain processor logic); small behavioral arrays (`ram.v`) collapse into standard-cell registers when only subset addresses are exercised.
- **Floorplanning & PDN on Small Cores:** Sub-100 µm cores trigger automatic PDN pitch scaling (`6-pdn.log`) and benefit from moderate utilization (`FP_CORE_UTIL = 30`) so routing stays congestion-free.
- **Buffering & Area Growth:** Placement resizer (`155` resized cells + `15` buffers) and CTS (`3` clock buffers) noticeably grow cell area (`1866.79` → `2041 µm²`) while maintaining clean timing slack.
- **Timing Corners & Signoff Rigor:** Extracted min/max/nom corners tighten hold slack (`0.28 ns` ideal → `0.07 ns` min-corner extracted), highlighting why post-route parasitic STA, full Magic DRC, antenna checks, and LVS (noting LEF vs. GDS extraction scope) are all essential before calling a layout complete.

---

## 12. Future Improvements

- Tighten `CLOCK_PERIOD` below `20.0 ns` (e.g., `10 ns`, `6 ns`, `5 ns`) to characterize the true post-route $F_{\max}$ limit.
- Perform full transistor-level GDS-extracted LVS (in addition to LEF-mode LVS) and full IR-drop / EM signoff with explicit pad/bump definitions.
- Expand the instruction ROM and connect an addressable instruction/data bus or peripheral interface so the 16 × 4 RAM exercises all 16 words.
- Package a dedicated hardened OpenRAM macro (or register-file macro) if scaling data memory width/depth.

---

## Acknowledgments

- Base 4-bit multi-cycle processor RTL source noted in [`mc4bit-openlane-student/README-source.md`](mc4bit-openlane-student/README-source.md) (`yashi-here/4bit-multicycle-processor`), adapted for OpenLane (`cpu_top` debug outputs & `tb_check.v`).
- Open-source RTL-to-GDSII toolchain by OpenLane, OpenROAD, Yosys, Magic, Netgen, KLayout, Ciel, and the SkyWater SKY130 PDK contributors.
