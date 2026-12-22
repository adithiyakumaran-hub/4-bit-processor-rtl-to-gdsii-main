# Architecture — 4-Bit Multi-Cycle Processor (`cpu_top`)

## 1. Overview

The design is a **4-bit multi-cycle processor** (`cpu_top`) implemented in synthesizable Verilog HDL (`mc4bit-openlane-student/src/`). Each instruction is 12 bits wide, fetched from an internal combinational ROM, decoded into a 4-bit opcode and two 4-bit operands, and executed over a deterministic multi-cycle control sequence managed by a Finite State Machine (FSM).

To keep the processor observable during ASIC synthesis (the original source top module had only `clk` and `reset` with no output ports, which caused Yosys to optimize away unobservable logic), `cpu_top` exposes three 4-bit debug output buses (`pc_dbg`, `alu_dbg`, `mem_dbg`).

---

## 2. Top-Level Interface (`cpu_top.v`)

| Port | Direction | Width | Connected Internal Signal | Description |
|---|---|---|---|---|
| `clk` | `input` | 1 | Global clock | Drives PC, FSM, RAM, and registered ALU |
| `reset` | `input` | 1 | Asynchronous active-high reset | Resets PC, FSM state, `alu_result_reg`, and ALU outputs |
| `pc_dbg` | `output` | 4 | `pc_out[3:0]` | Current 4-bit Program Counter address |
| `alu_dbg` | `output` | 4 | `alu_out[3:0]` | Registered 4-bit ALU result (`u_alu.f`) |
| `mem_dbg` | `output` | 4 | `mem_rdata[3:0]` | 4-bit data read from RAM |

---

## 3. Block Diagram

```mermaid
flowchart LR
    CLK["clk / reset"] --> PC["pc (u_pc)\n4-bit Program Counter"]
    PC -->|"pc_out[3:0]"| ROM["rom (u_rom)\n16x12 Program ROM"]
    PC -->|"pc_dbg[3:0]"| OUT_PC(["pc_dbg[3:0]"])
    ROM -->|"instr[11:0]"| DEC["decoder (u_dec)\nopcode, op1, op2"]
    DEC -->|"opcode, op1, op2"| FSM["fsm (u_fsm)\n6-State Control + alu_result_reg"]
    FSM -->|"pc_en"| PC
    FSM -->|"mem_rd, mem_wr\nmem_addr, mem_wdata"| RAM["ram (u_ram)\n16x4 Sync RAM"]
    RAM -->|"mem_rdata[3:0]"| FSM
    RAM -->|"mem_dbg[3:0]"| OUT_MEM(["mem_dbg[3:0]"])
    FSM -->|"alu_a, alu_b, alu_sel"| ALU["reg_alu (u_alu)\n4-bit ALU + fulladder4"]
    ALU -->|"alu_out[3:0]"| FSM
    ALU -->|"alu_dbg[3:0]"| OUT_ALU(["alu_dbg[3:0]"])
```

---

## 4. Module Breakdown

### 4.1 Program Counter (`src/pc.v` — `pc`)
- 4-bit register `pc_out[3:0]`.
- Asynchronous active-high `reset` clears `pc_out <= 4'b0000`.
- Increments (`pc_out <= pc_out + 1`) on `posedge clk` when `enable` (`pc_en`) is asserted by the FSM during `STORE`.

### 4.2 Program Memory (`src/rom.v` — `rom`)
- Combinational 16-entry × 12-bit ROM addressed by `pc_out[3:0]`.
- Stores a 12-instruction verification program (`addr` `0` through `11`) plus a `default` hold instruction (`12'b0000_0000_0000`):

| Address | Binary Encoding (`opcode_op1_op2`) | Operation on `MEM[5]` | Expected `MEM[5]` After `STORE` |
|---|---|---|---|
| `0` | `0000_0101_0000` | `PASS` (`MEM[5]`) | `0` |
| `1` | `0001_0101_0000` | `INC` (`MEM[5] + 1`) | `1` |
| `2` | `0001_0101_0000` | `INC` (`MEM[5] + 1`) | `2` |
| `3` | `0010_0101_0010` | `ADD` (`MEM[5] + 2`) | `4` |
| `4` | `0010_0101_0011` | `ADD` (`MEM[5] + 3`) | `7` |
| `5` | `0101_0101_0001` | `SUB` (`MEM[5] - 1`) | `6` |
| `6` | `1000_0101_0011` | `OR` (`MEM[5] \| 3`) | `7` |
| `7` | `1001_0101_0010` | `XOR` (`MEM[5] ^ 2`) | `5` |
| `8` | `1010_0101_0001` | `AND` (`MEM[5] & 1`) | `1` |
| `9` | `1011_0101_0000` | `NOT` (`~MEM[5]`) | `14` (`4'b1110`) |
| `10` | `1110_0101_0000` | `SHL` (`MEM[5] << 1`) | `12` (`4'b1100`) |
| `11` | `1111_0101_0000` | `SHR` (`MEM[5] >> 1`) | `6` (`4'b0110`) |
| `12–15` | `0000_0000_0000` | `HOLD` (`MEM[0]` pass) | — |

### 4.3 Instruction Decoder (`src/decoder.v` — `decoder`)
- Purely combinational bit-slicer splitting `instr[11:0]`:
  - `opcode = instr[11:8]` (ALU operation selector)
  - `op1    = instr[7:4]` (RAM address for read and write-back)
  - `op2    = instr[3:0]` (4-bit immediate operand `B`)

### 4.4 Control Unit (`src/fsm.v` — `fsm`)
- 6-state Moore/Mealy-style multi-cycle controller (`state[2:0]`, `next_state[2:0]`) with an internal 4-bit register `alu_result_reg`:
  - `INIT` (`3'b000`): Reset entry state; transitions immediately to `FETCH`.
  - `FETCH` (`3'b001`): Drives `mem_rd = 1`, `mem_addr = op1` to read the source operand from RAM.
  - `WAIT_RD` (`3'b010`): Waits one cycle for synchronous RAM `dataout` (`mem_rdata`) to settle.
  - `EXECUTE` (`3'b011`): Drives `alu_a = mem_rdata`, `alu_b = op2`, `alu_sel = opcode`.
  - `WAIT_ALU` (`3'b100`): Captures the registered ALU output (`alu_result_reg <= alu_out`).
  - `STORE` (`3'b101`): Asserts `mem_wr = 1`, `mem_addr = op1`, `mem_wdata = alu_result_reg`, and `pc_en = 1` to write the result back to RAM and advance `PC`, then returns to `FETCH`.
  - `default`: Recovers to `INIT`.

```mermaid
stateDiagram-v2
    [*] --> INIT : reset = 1
    INIT --> FETCH
    FETCH --> WAIT_RD : mem_rd=1, mem_addr=op1
    WAIT_RD --> EXECUTE : wait RAM read
    EXECUTE --> WAIT_ALU : drive alu_a, alu_b, alu_sel
    WAIT_ALU --> STORE : capture alu_result_reg
    STORE --> FETCH : mem_wr=1, pc_en=1
```

### 4.5 Data Memory (`src/ram.v` — `ram`)
- 16 × 4-bit synchronous single-port RAM (`reg [3:0] mem [0:15]`), with `csn = ~(mem_rd | mem_wr)` (active-low chip select) and `rwn = mem_rd` (`1` = read, `0` = write).
- Includes an `initial` loop zeroing `mem[0..15]` for simulation.
- **Physical Synthesis Note:** Because the ROM program only addresses `MEM[5]` (instructions 0–11) and `MEM[0]` (default hold), Yosys optimizes away unreferenced storage and maps the active sequential elements directly into SKY130 standard-cell flip-flops (`0` inferred SRAM memory bits).

### 4.6 Registered 4-Bit ALU (`src/reg_alu.v`, `src/fulladder4.v`, `src/fulladder.v`)
- `reg_alu` computes combinational results (`f_comb`, `cout_comb`) and registers them on `posedge clk` (`f[3:0]`, `cout`). Note: `cin` at `cpu_top` is tied to `1'b0`, and `alu_cout` is left internal.
- Arithmetic operations share a single 4-bit ripple-carry adder (`fulladder4` composed of four 1-bit `fulladder` cells):

| `sel` | Operation | Adder `add_b` / `add_cin` or Logic |
|---|---|---|
| `4'b0000` | `PASS A` | `a` |
| `4'b0001` | `INC` | `a + 0 + 1` |
| `4'b0010` | `ADD` | `a + b + cin` |
| `4'b0011` | `ADDC` | `a + b + 1` |
| `4'b0100` | `A + ~B` | `a + ~b + cin` |
| `4'b0101` | `SUB` | `a + ~b + 1` |
| `4'b0110` | `DEC` | `a + 4'b1111 + cin` |
| `4'b0111` | `PASS A` | `a` |
| `4'b1000` | `OR` | `a \| b` |
| `4'b1001` | `XOR` | `a ^ b` |
| `4'b1010` | `AND` | `a & b` |
| `4'b1011` | `NOT` | `~a` |
| `4'b1100` | `NAND` | `~(a & b)` |
| `4'b1101` | `XNOR` | `~(a ^ b)` |
| `4'b1110` | `SHL` | `a << 1` |
| `4'b1111` | `SHR` | `a >> 1` |
