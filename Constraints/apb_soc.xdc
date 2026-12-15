# APB SoC peripheral subsystem - initial 100 MHz clock constraint
create_clock -period 10.000 -name PCLK [get_ports PCLK]

# Note: Input/output delays are intentionally not specified in this initial
# internal-clock estimate. Add board/interface-specific I/O timing constraints
# before treating external I/O paths as fully constrained.
