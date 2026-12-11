# Parameterized AXI4-Stream Dual-Clock Asynchronous FIFO

A synthesizable, parameterized **Dual-Clock Asynchronous FIFO** implemented in Verilog and integrated with industry-standard **AXI4-Stream interfaces** (`TVALID` / `TREADY`).

The design enables reliable data transfer between two independent asynchronous clock domains using Gray-coded pointers and two-stage synchronizers to minimize clock domain crossing (CDC) metastability risks.

The FIFO is configured with:

- **Data Width:** 32 bits
- **FIFO Depth:** 16 words
- **Write Clock:** 100 MHz
- **Read Clock:** 66.67 MHz
- **Target FPGA:** Xilinx Artix-7

---

## 1. Features

- **Asynchronous FIFO Architecture:** Supports independent write and read clock domains.
- **CDC Safety:** Uses Binary-to-Gray pointer conversion and two-stage synchronizers to minimize metastability risks.
- **AXI4-Stream Compatibility:** Implements standard `TVALID` and `TREADY` handshaking.
- **Automatic Backpressure:** Maps FIFO full and empty conditions to AXI4-Stream flow control.
- **Parameterized Design:** Configurable `DATA_WIDTH` and `ADDR_WIDTH`.
- **Vivado IP Integration:** Packaged as a reusable custom AXI4-Stream IP core for Vivado IP Integrator.
- **Self-Checking Verification:** Includes a testbench with scoreboard-based data integrity checking and randomized downstream backpressure.

---

## 2. Architecture Overview

The design consists of independent write and read clock domains connected through a dual-port memory.

### Block Diagram

```text
           Write Domain (100 MHz)              Read Domain (66.67 MHz)
       +---------------------------+       +---------------------------+
       |                           |       |                           |
       |  Write Pointer            |       |  Read Pointer             |
       |  (Binary -> Gray)          |       |  (Binary -> Gray)          |
       |       |                   |       |       |                   |
       |       v                   |       |       v                   |
       |  +-------------+          |       |  +-------------+          |
       |  | Full Logic  |          |       |  | Empty Logic |          |
       |  +-------------+          |       |  +-------------+          |
       |       |                   |       |       |                   |
       +-------|-------------------+       +-------|-------------------+
               |                                   |
         +-----v------+                      +-----v------+
         | 2-FF CDC   |                      | 2-FF CDC   |
         | Synchronizer|                      | Synchronizer|
         +-----|------+                      +------|-----+
               |                                    |
               +---------------+--------------------+
                               |
                    +----------v----------+
                    |                     |
                    |    Dual-Port RAM    |
                    |     (FIFO Memory)   |
                    |                     |
                    +---------------------+

 S_AXIS                                           M_AXIS
   |                                                 ^
   v                                                 |
 Write Interface                              Read Interface
```

### Working Principle

1. **Write Operation:** Incoming AXI4-Stream data is accepted when `s_axis_tvalid` and `s_axis_tready` are both HIGH.
2. **Read Operation:** Data is transferred to the output when `m_axis_tvalid` and `m_axis_tready` are both HIGH.
3. **Pointer Management:** Binary pointers track memory addresses, while Gray-coded pointers are used for safe clock-domain synchronization.
4. **CDC Synchronization:** Two-stage flip-flop synchronizers transfer Gray-coded pointers between clock domains.
5. **Full Detection:** The write-side control logic detects when the FIFO is full and deasserts `s_axis_tready`.
6. **Empty Detection:** The read-side control logic detects when the FIFO is empty and deasserts `m_axis_tvalid`.

---

## 3. Design Specifications

| Parameter          | Value          |
| ------------------ | -------------- |
| HDL                | Verilog        |
| Data Width         | 32 bits        |
| FIFO Depth         | 16 words       |
| Address Width      | 4 bits         |
| Pointer Width      | 5 bits         |
| Write Clock        | 100 MHz        |
| Read Clock         | 66.67 MHz      |
| Interface Standard | AXI4-Stream    |
| FPGA Family        | Xilinx Artix-7 |
| Design Tool        | Xilinx Vivado  |
| Simulation Tool    | Vivado XSim    |

The FIFO depth is configurable using:

```verilog
parameter DATA_WIDTH = 32;
parameter ADDR_WIDTH = 4;

localparam DEPTH = (1 << ADDR_WIDTH);
```

---

## 4. Clock Domain Crossing (CDC) Implementation

Safe asynchronous communication is achieved through the following techniques:

### Binary-to-Gray Code Conversion

The binary read and write pointers are converted into Gray code before being transferred between clock domains.

Gray code ensures that only one bit changes between consecutive pointer values, reducing the possibility of inconsistent pointer sampling.

### Two-Stage Synchronizers

Two-stage flip-flop synchronizers are used to synchronize Gray-coded pointers across clock domains.

The synchronizer registers use Vivado-specific attributes:

```verilog
(* ASYNC_REG = "TRUE" *)
```

These attributes help Vivado identify and optimize synchronizer registers during implementation.

### Full and Empty Detection

- **Full Condition:** Determined using the synchronized read pointer and current write pointer.
- **Empty Condition:** Determined by comparing the current read pointer with the synchronized write pointer.

---

## 5. AXI4-Stream Interface

The FIFO supports standard AXI4-Stream ready/valid handshaking.

| Signal          | Direction | Description                            |
| --------------- | --------- | -------------------------------------- |
| `s_axis_tdata`  | Input     | Incoming data                          |
| `s_axis_tvalid` | Input     | Indicates valid input data             |
| `s_axis_tready` | Output    | Indicates FIFO can accept data         |
| `m_axis_tdata`  | Output    | FIFO output data                       |
| `m_axis_tvalid` | Output    | Indicates valid output data            |
| `m_axis_tready` | Input     | Indicates downstream receiver is ready |

### Write Interface

Data is written into the FIFO when:

```verilog
s_axis_tvalid && s_axis_tready
```

### Read Interface

Data is consumed from the FIFO when:

```verilog
m_axis_tvalid && m_axis_tready
```

This handshake mechanism ensures reliable data transfer while supporting downstream backpressure.

---

## 6. Repository Structure

```text
axi4-stream-async-fifo/
│
├── rtl/
│   ├── axi_async_fifo_top.v
│   ├── async_fifo_core.v
│   ├── fifo_mem.v
│   ├── wptr_full.v
│   ├── rptr_empty.v
│   ├── sync_r2w.v
│   └── sync_w2r.v
│
├── sim/
│   └── tb_axi_async_fifo.v
│
├── constraints/
│   └── timing.xdc
│
├── docs/
│   ├── simulation_waveform.png
│   ├── timing_summary.png
│   └── cdc_report.png
│
├── LICENSE
└── README.md
```

---

## 7. Verification and Simulation

The design was functionally verified using **Xilinx Vivado XSim**.

A self-checking Verilog testbench was developed with:

- Independent write and read clock generation.
- Scoreboard-based data integrity verification.
- Randomized downstream backpressure.
- FIFO full and empty condition testing.
- Verification of AXI4-Stream handshaking.
- Data ordering and loss detection.

### Simulation Results

| Verification Metric         | Result     |
| --------------------------- | ---------- |
| Total Words Transferred     | 40         |
| Successfully Verified Words | 40         |
| Data Mismatches             | 0          |
| Simulation Status           | PASS       |
| Downstream Backpressure     | Randomized |

The simulation successfully verified all 40 transferred words without data mismatches under randomized downstream backpressure.

---

## 8. FPGA Implementation Results

The design was synthesized and implemented for the **Xilinx Artix-7 FPGA** using Vivado.

### Timing Analysis

| Metric                     |    Result |
| -------------------------- | --------: |
| Worst Negative Slack (WNS) | +6.725 ns |
| Worst Hold Slack (WHS)     | +0.097 ns |
| Failing Timing Endpoints   |         0 |

### Clock Configuration

| Clock Domain | Frequency | Clock Period |
| ------------ | --------: | -----------: |
| Write Clock  |   100 MHz |        10 ns |
| Read Clock   | 66.67 MHz |        15 ns |

### Resource Utilization

| Resource   | Utilization |
| ---------- | ----------: |
| LUTs       |          46 |
| Flip-Flops |          40 |

### CDC Analysis

The Vivado Clock Domain Crossing analysis reported:

| CDC Metric                      | Result |
| ------------------------------- | -----: |
| Safe CDC Paths                  |      5 |
| Unsafe CDC Paths                |      0 |
| Synchronizers Missing ASYNC_REG |      0 |

The reported CDC analysis showed no unsafe crossings or synchronizers missing the `ASYNC_REG` attribute.

---

## 9. Results and Reports

Implementation and verification reports are available in the `docs/` directory.

### Behavioral Simulation Waveform

Demonstrates asynchronous write and read operations, AXI4-Stream handshaking, and randomized downstream backpressure.

### Post-Implementation Timing Summary

Shows the timing analysis results obtained after FPGA implementation.

### Clock Domain Crossing Report

Shows the CDC analysis results for the asynchronous pointer synchronization paths.

---

## 10. Tools and Technologies

- **HDL:** Verilog
- **FPGA Design:** Xilinx Vivado
- **Simulation:** Vivado XSim
- **Target Architecture:** Xilinx Artix-7
- **Interface Protocol:** AXI4-Stream
- **CDC Techniques:** Gray Code Encoding, Two-Stage Synchronization
- **Verification:** Self-Checking Testbench, Scoreboard, Randomized Testing

---

## 11. License

This project is licensed under the [MIT License](LICENSE).
