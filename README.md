# APB SoC Peripheral Subsystem

A memory-mapped APB-style peripheral subsystem implemented in SystemVerilog and developed using AMD Xilinx Vivado.

## Architecture

The design integrates:
- APB address decoding and response multiplexing
- 8-bit GPIO peripheral
- 32-bit programmable timer
- Interrupt controller with GPIO and timer interrupt sources

The APB master is provided by the simulation testbench. This project does not include a processor core.

## Repository structure

- `RTL/`: synthesizable SystemVerilog modules
- `Testbench/`: APB subsystem testbench
- `Constraints/`: Vivado timing constraints
- `Reports/`: synthesis and timing reports
- `Documentation/`: supplementary project documentation

## Simulation

In Vivado:
1. Add the four files in `RTL/` as Design Sources.
2. Add `Testbench/apb_soc_tb.sv` as a Simulation Source.
3. Set the testbench module as the simulation top and run Behavioral Simulation.

The project author reports that all testbench tests completed successfully. Re-run simulation after cloning to reproduce the result.

## Synthesis and timing

1. Set `apb_soc_top` as the synthesis top.
2. Add `Constraints/apb_soc.xdc`.
3. Run synthesis and generate utilization and timing reports.

The included baseline reports identify Vivado 2026.1, design top `apb_soc_top`, and target device `xc7vx485tffg1157-1`.

### Baseline utilization

- Slice LUTs: 197
- Slice registers: 113
- Block RAM tiles: 0
- DSPs: 0
- BUFGCTRL: 1

### Baseline timing summary

- Clock: PCLK, 10 ns period (100 MHz)
- WNS: 6.709 ns
- TNS: 0 ns
- WHS: 0.151 ns
- THS: 0 ns

**Constraint caveat:** the timing report records 76 input ports without input delays and 41 output ports without output delays. The reported internal clock paths meet the stated 10 ns clock constraint, but external I/O timing is not fully constrained. Treat this as an initial synthesis timing report, not complete board-level timing sign-off.

## Target device

The reports target a Virtex-7 `xc7vx485tffg1157-1`. No physical FPGA board is required for RTL simulation and synthesis. Power and timing values are tool estimates, not measurements from physical hardware.
