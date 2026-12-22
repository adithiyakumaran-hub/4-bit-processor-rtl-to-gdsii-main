# RTL-to-GDSII Implementation Flow

This document records the exact toolchain, commands, and stage-by-stage execution flow used to verify the 4-bit processor (`cpu_top`) in RTL simulation and compile it down to a verified SKY130A GDSII layout using OpenLane `v1.0.2`.

> For the accompanying slide deck covering the 9 conceptual stages of physical design, see [`Physical_Design_in_VLSI_Presentation.pdf`](Physical_Design_in_VLSI_Presentation.pdf).

---

## 1. Environment & Pinned Versions

| Component | Version / Revision |
|---|---|
| Host OS | Windows 11 with WSL2 (`Ubuntu-24.04`) |
| Container Engine | Docker Desktop `4.100.1` (`wsl2` engine) |
| OpenLane | `v1.0.2` (`ghcr.io/the-openroad-project/openlane:ff5509f65b17bfa4068d5336495ab1718987ff69-amd64`) |
| PDK | `sky130A` via `ciel v3.3.0` (`open_pdks 0fe599b2afb6708d281543108caf8310912f54af`) |
| Standard-Cell Library | `sky130_fd_sc_hd` |
| RTL Simulator | Icarus Verilog `12.0` (`iverilog` / `vvp`) |
| Layout Viewer | KLayout `0.30.13` with `sky130A.lyp` |

---

## 2. Step 1 — RTL Functional Verification (Pre-Synthesis)

Executed inside WSL (`~/mc4bit-openlane-student`) prior to OpenLane synthesis:

```bash
cd ~/mc4bit-openlane-student
iverilog -g2012 -s tb_check -o /tmp/mc4bit_tb src/*.v tb/tb_check.v
vvp /tmp/mc4bit_tb
```

- `tb/tb_check.v` monitors `DUT.u_ram.mem[5]` after each `STORE` state (`3'b101`) across all 12 instructions and checks the sequence `0, 1, 2, 4, 7, 6, 7, 5, 1, 14, 12, 6`.
- Output: `TB_CHECK PASS: 12/12 instructions correct`.

---

## 3. Step 2 — Launch Pinned OpenLane Container

```bash
export PDK_ROOT="$HOME/.ciel"
export PDK=sky130A

docker run --rm -it \
  -v "$HOME/mc4bit-openlane-student:/design" \
  -v "$PDK_ROOT/sky130A:/pdk/sky130A:ro" \
  -e PDK_ROOT=/pdk \
  -e PDK=sky130A \
  ghcr.io/the-openroad-project/openlane:ff5509f65b17bfa4068d5336495ab1718987ff69-amd64
```

Inside the container, the interactive Tcl flow is started and configured for run tag `mc4bit_demo_01`:

```tcl
./flow.tcl -interactive
prep -design /design -tag mc4bit_demo_01
```

---

## 4. Step 3 — Stage-by-Stage Physical Design Commands

### 4.1 Synthesis (`run_synthesis`)
- **Tools:** Yosys + ABC + OpenSTA (`1-synthesis.log`, `2-sta.log`).
- Maps behavioral Verilog (`src/*.v`) to `sky130_fd_sc_hd` standard cells under a `20.0 ns` provisional clock period (`50 MHz`).
- Artifacts: [`Physical_Design/Synthesis/`](../Physical_Design/Synthesis/).

### 4.2 Floorplanning & Power Distribution Network (`run_floorplan`)
- **Tools:** OpenROAD `init_fp`, `place_pins`, `tapcell`, `pdngen`.
- Sets core utilization (`FP_CORE_UTIL = 30`), places perimeter I/O pins, inserts 58 endcaps and 77 tapcells, and builds the `VPWR`/`VGND` power grid (automatically scaled down for the compact ~78.7 µm × 78.9 µm core).
- Artifacts: [`Physical_Design/Floorplanning/`](../Physical_Design/Floorplanning/).

### 4.3 Placement (`run_placement`)
- **Tools:** OpenROAD global placement (`replace`), placement resizer (`rsz`), detailed placement (`dpl`), and OpenSTA (`11-dpl_sta.log`).
- Resizer inserts I/O and net buffers (`1` input, `12` output, `2` internal) and sizes `155` instances; detailed placement legalizes rows and mirrors `78` instances to reduce HPWL to `3448.6 µm`.
- Artifacts: [`Physical_Design/Placement/`](../Physical_Design/Placement/).

### 4.4 Clock Tree Synthesis (`run_cts`)
- **Tools:** TritonCTS / OpenROAD CTS + OpenSTA (`12-cts.log`, `13-cts_sta.log`).
- Builds a balanced clock tree from `1` clock root (`clk`) to `27` sequential sinks using `3` clock buffers across `3` clock subnets, then legalizes cell rows.
- Artifacts: [`Physical_Design/CTS/`](../Physical_Design/CTS/).

### 4.5 Global & Detailed Routing (`run_routing`)
- **Tools:** OpenROAD Resizer (`14-resizer_design.log`), FastRoute/GRT with antenna repair (`18-global.log`), Fill insertion (`21-fill.log`), TritonRoute/DRT (`22-detailed.log`), and wire-length check (`23-wire_lengths.log`).
- Inserts `467` filler cells and completes detailed routing across `met1`–`met4` (`1297` vias, `4285 µm` total routed signal wire) with zero routing DRC violations.
- Artifacts: [`Physical_Design/Routing/`](../Physical_Design/Routing/).

### 4.6 Parasitic Extraction & Multi-Corner Post-Route STA (`run_parasitics_sta`)
- **Tools:** OpenRCX + OpenSTA (`25-rcx_mcsta.min.log`, `27-rcx_mcsta.max.log`, `29-rcx_mcsta.nom.log`, `30-rcx_sta.log`).
- Extracts routed RC parasitics (SPEF) at `min`, `max`, and `nom` process corners and verifies setup/hold timing against the `cpu_top.sdc` constraints.

### 4.7 GDSII Streamout & Signoff Verification
```tcl
set_netlist /design/runs/mc4bit_demo_01/results/routing/cpu_top.pnl.v
run_magic
run_magic_spice_export
run_magic_drc
run_lvs
run_antenna_check
exit
```
- `run_magic`: Streams out [`GDSII/cpu_top.gds`](../GDSII/cpu_top.gds) along with `.mag`, `.lef`, `.lib`, and `.sdf` views (`31-gdsii.log`).
- `run_magic_spice_export`: Exports LEF-mode SPICE netlist for LVS (`32-spice.log`).
- `run_magic_drc`: Runs Magic full-layout DRC (`drc(full)`) under `sky130A` (`33-drc.log`, `drc.rpt`).
- `run_lvs`: Runs Netgen LEF-mode LVS comparing extracted layout devices/nets against the powered Verilog netlist (`36-lvs.lef.log`, `36-cpu_top.lvs.rpt`).
- `run_antenna_check`: Runs OpenROAD Antenna Rule Checker (`37-arc.log`, `37-antenna_violators.rpt`).

---

## 5. Step 4 — Layout Visualization in KLayout

On Windows, [`cpu_top.gds`](../GDSII/cpu_top.gds) is opened in **KLayout `0.30.13`** together with `sky130A.lyp` layer properties (either via **File → Load Layer Properties** or via `-l sky130A.lyp`).
