# Physical Design Results & Signoff Summary (`mc4bit_demo_01`)

All values in this report are extracted directly from the generated reports and logs of OpenLane run `mc4bit_demo_01` (`cpu_top` on `sky130A` / `sky130_fd_sc_hd`).

---

## 1. Functional Verification (RTL Pre-Check)

| Check | Command | Result |
|---|---|---|
| Behavioral Simulation (`tb/tb_check.v`) | `iverilog -g2012 -s tb_check -o /tmp/mc4bit_tb src/*.v tb/tb_check.v && vvp /tmp/mc4bit_tb` | **`TB_CHECK PASS: 12/12 instructions correct`** (`MEM[5]` = `0, 1, 2, 4, 7, 6, 7, 5, 1, 14, 12, 6`) |

---

## 2. Area, Utilization & Cell Statistics Across Stages

> Note: Synthesis **cell area** (`1866.79 µm²`) counts only the initial mapped standard cells before placement buffering/sizing, whereas **placement**, **CTS**, and **routing** design areas include inserted I/O/net buffers, resized cells, and clock buffers inside the fixed `6204.70 µm²` floorplan core.

| Stage | Metric Source | Area | Core Utilization | Key Details |
|---|---|---|---|---|
| **Synthesis** | [`1-synthesis.AREA_0.stat.rpt`](../Physical_Design/Synthesis/1-synthesis.AREA_0.stat.rpt) | `1866.7904 µm²` (cell area) | — | `180` mapped standard cells (`15` `dfrtp_2` + `12` `dfxtp_2` flip-flops), `0` memory bits |
| **Floorplan** | [`3-initial_fp_core_area.rpt`](../Physical_Design/Floorplanning/3-initial_fp_core_area.rpt) / [`3-initial_fp_die_area.rpt`](../Physical_Design/Floorplanning/3-initial_fp_die_area.rpt) | Core: `78.66 × 78.88 µm` (`6204.70 µm²`)<br>Die: `89.925 × 100.645 µm` (`9050.50 µm²`) | `30%` target | `58` endcaps, `77` tapcells (`5-tap.log`); `VPWR` (`603` nodes) & `VGND` (`603` nodes) connected (`6-pdn.log`) |
| **Placement** | [`11-dpl_sta.log`](../Physical_Design/Placement/11-dpl_sta.log) / [`10-detailed.log`](../Physical_Design/Placement/10-detailed.log) | `1934 µm²` | `31%` | Resizer added `1` in / `12` out / `2` net buffers, resized `155` cells; HPWL `3448.6 µm` |
| **CTS** | [`13-cts_sta.log`](../Physical_Design/CTS/13-cts_sta.log) / [`12-cts.log`](../Physical_Design/CTS/12-cts.log) | `2009 µm²` | `32%` | `1` clock root, `3` buffers, `3` clock subnets, `27` sinks; HPWL `3550.7 µm` |
| **Routing (GRT)** | [`20-grt_sta.log`](../Physical_Design/Routing/20-grt_sta.log) / [`22-detailed.log`](../Physical_Design/Routing/22-detailed.log) | `2041 µm²` | `33%` | `15` cells resized in GRT resizer; `467` filler cells; `200` routed nets, `4285 µm` total wire, `1297` vias |

### Synthesis Check Note
- [`1-synthesis.AREA_0.chk.rpt`](../Physical_Design/Synthesis/1-synthesis.AREA_0.chk.rpt) flags `12` warnings (`pc_dbg[3:0]`, `mem_dbg[3:0]`, `alu_dbg[3:0]` reported as `"used but has no driver"`).
- Inspection of [`cpu_top.synth.v`](../Physical_Design/Synthesis/cpu_top.synth.v) shows flip-flop `.Q(...)` outputs driving those ports (lines 1030–1175). Both observations are preserved transparently in the synthesis reports.

---

## 3. Routing Wirelength Breakdown

Extracted from [`22-detailed.log`](../Physical_Design/Routing/22-detailed.log) and [`23-wire_lengths.csv`](../Physical_Design/Routing/23-wire_lengths.csv):

| Metal Layer | Detailed Route Wire Length |
|---|---|
| `li1` | `0 µm` |
| `met1` | `2167 µm` |
| `met2` | `2014 µm` |
| `met3` | `82 µm` |
| `met4` | `21 µm` |
| `met5` | `0 µm` (signal; `met4`/`met5` carry PDN straps) |
| **Total Signal Wire** | **`4285 µm`** (`4285.385 µm` across `200` nets in CSV) |
| **Total Vias** | **`1297`** |
| **Longest Net** | `clknet_1_0__leaf_clk` (`167.88 µm`) |

---

## 4. Static Timing Analysis (20.0 ns / 50 MHz Target Clock)

> All slack numbers are evaluated against the run's `20.0 ns` provisional clock constraint (`cpu_top.sdc`), not as a claim of maximum achievable frequency.

| Stage / Corner | Source Log | TNS (ns) | WNS (ns) | Worst Setup Slack (`-max`) | Worst Hold Slack (`-min`) |
|---|---|---|---|---|---|
| Synthesis (ideal clock) | [`2-sta.log`](../Physical_Design/Synthesis/2-sta.log) | `0.00` | `0.00` | `15.14 ns` | `0.28 ns` |
| Post-Placement | [`11-dpl_sta.log`](../Physical_Design/Placement/11-dpl_sta.log) | `0.00` | `0.00` | `14.88 ns` | `0.28 ns` |
| Post-CTS | [`13-cts_sta.log`](../Physical_Design/CTS/13-cts_sta.log) | `0.00` | `0.00` | `14.60 ns` | `0.26 ns` |
| Global-Route Estimate | [`20-grt_sta.log`](../Physical_Design/Routing/20-grt_sta.log) | `0.00` | `0.00` | `14.70 ns` | `0.24 ns` |
| **Post-Route Extracted — Min Corner** | [`25-rcx_mcsta.min.log`](../Physical_Design/Signoff/25-rcx_mcsta.min.log) | `0.00` | `0.00` | **`13.54 ns`** | **`0.07 ns`** |
| **Post-Route Extracted — Max Corner** | [`27-rcx_mcsta.max.log`](../Physical_Design/Signoff/27-rcx_mcsta.max.log) | `0.00` | `0.00` | **`13.48 ns`** | **`0.08 ns`** |
| **Post-Route Extracted — Nominal Corner** | [`30-rcx_sta.log`](../Physical_Design/Signoff/30-rcx_sta.log) | `0.00` | `0.00` | **`14.53 ns`** | **`0.27 ns`** |

- Nominal post-route clock skew (`30-rcx_sta.log`): `0.03 ns` (clock latencies `0.36 ns` / `0.31 ns`, CRPR `-0.02 ns`).
- Physical-only cells (`sky130_fd_sc_hd__tapvpwrvgnd_1`, `sky130_ef_sc_hd__decap_12`, `sky130_fd_sc_hd__fill_1`, `sky130_fd_sc_hd__fill_2`) are blackboxed during STA (`warnings.log`) as they are not timing logic paths.

---

## 5. Physical Verification & Signoff

| Verification Check | Tool / Mode | Report / Log | Outcome |
|---|---|---|---|
| **Detailed Route DRC** | OpenROAD DRT | [`22-detailed.log`](../Physical_Design/Routing/22-detailed.log) | `No DRC violations after detailed routing.` |
| **GDSII Streamout** | Magic `8.3 rev 413` | [`31-gdsii.log`](../Physical_Design/Signoff/31-gdsii.log) | [`cpu_top.gds`](../GDSII/cpu_top.gds) (`967,366` bytes / `945 KB`) |
| **Full-Layout DRC** | Magic `drc(full)` (`sky130A`) | [`drc.rpt`](../Physical_Design/Signoff/drc.rpt), [`33-drc.log`](../Physical_Design/Signoff/33-drc.log) | `No errors found.` (`COUNT: 0`) |
| **LVS** | Netgen (**LEF-mode** cell-level comparison) | [`36-cpu_top.lvs.rpt`](../Physical_Design/Signoff/36-cpu_top.lvs.rpt), [`36-lvs.lef.log`](../Physical_Design/Signoff/36-lvs.lef.log) | `Circuits match uniquely.` (`206` devices, `202` nets on both sides; `Total errors = 0`) |
| **Antenna Check** | OpenROAD Antenna Rule Checker | [`37-arc.log`](../Physical_Design/Signoff/37-arc.log), [`37-antenna_violators.rpt`](../Physical_Design/Signoff/37-antenna_violators.rpt) | `Found 0 net violations.` / `Found 0 pin violations.` (empty violator reports) |

> **Scope Note:** LVS was executed in **LEF mode** (`Running Magic Spice Export from LEF`), which validates cell-level connectivity and device counts rather than full transistor-level GDS extraction. This completed educational/portfolio flow is not a foundry tapeout submission.
