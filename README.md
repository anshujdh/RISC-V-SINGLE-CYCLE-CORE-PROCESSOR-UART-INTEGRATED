# RISC-V Single-Cycle Processor with UART Integration

A Verilog implementation of a single-cycle RISC-V processor integrated with a memory-mapped UART peripheral. The project combines processor execution, memory access, UART serial communication, CSR logic, and trap/interrupt control.

## Architecture

The processor top module is `Single_Cycle_top`.

Major components:
- Program Counter and PC adder
- Instruction memory and register file
- Main decoder and ALU decoder
- ALU and immediate generator
- Data memory
- CSR bank
- Trap controller
- UART MMIO peripheral
- UART transmitter, receiver, and baud-rate generator

## UART Integration

The UART is accessed through memory-mapped I/O. The processor uses load/store instructions to communicate with the peripheral.

| Register | Offset | Access |
|---|---:|---|
| TXDATA | 0x00 | Write |
| RXDATA | 0x04 | Read |
| STATUS | 0x08 | Read |

UART peripheral address region: `0x00001000–0x0000101F`.

See [UART Memory Map](docs/memory_map.md).

## Verification

The project contains 39 Verilog testbench files.

Dedicated UART verification includes:
- UART MMIO register access and transmit/receive behavior.
- CPU-driven UART polling.
- TX byte transmission and RX data retrieval.
- RX ready/status behavior and clearing after RXDATA read.

Recorded UART test results:
- UART MMIO testbench: 10 passed, 0 failed.
- CPU UART polling testbench: 0 failures; end-to-end polling test passed.

The presence of a testbench in the repository does not imply that every testbench has passed. See [Verification Summary](docs/verification.md).

## FPGA Implementation

| Parameter | Result |
|---|---|
| Tool | AMD Xilinx Vivado 2025.2 |
| Target part | `xc7k70tfbv676-1` |
| Synthesis top | `Single_Cycle_top` |
| Clock constraint | 10 ns (100 MHz) |
| Post-route LUTs | 947 |
| Post-route flip-flops | 261 |
| Post-route WNS | +0.485 ns |
| Post-route WHS | +0.088 ns |
| TNS / THS | 0 ns / 0 ns |
| Routing errors | 0 |

These are Vivado implementation results for the configured target part.

### Implementation limitations

- The current XDC contains a clock constraint but no board-specific I/O pin assignments or I/O standards.
- Routed DRC reports NSTD-1, UCIO-1 and CFGBVS-1 issues.
- No bitstream was generated.
- Physical FPGA programming and hardware validation have not been performed.

The positive timing slack values apply to the paths covered by the current timing constraints. The timing report also identifies missing input/output delay constraints.

## Repository Structure

```text
.
├── rtl/                  # Synthesizable Verilog modules
├── testbench/            # Verilog testbenches
├── programs/             # Instruction memory initialization
├── constraints/          # XDC timing constraints
├── reports/
│   ├── synthesis/        # Synthesis reports and log
│   ├── implementation/   # Routed implementation reports and log
│   └── simulation/       # Reserved for simulation evidence
├── docs/
│   ├── architecture.md
│   ├── memory_map.md
│   └── verification.md
└── README.md
```

## Running Simulations

Install Icarus Verilog and GTKWave.

Example: compile and run the UART MMIO testbench from the repository root using PowerShell:

```powershell
iverilog -g2012 -o uart_mmio_sim `
  rtl/*.v testbench/tb_UART_MMIO.v

vvp uart_mmio_sim
```

For the CPU UART polling testbench:

```powershell
iverilog -g2012 -o cpu_uart_sim `
  rtl/*.v testbench/tb_CPU_UART_Polling.v

vvp cpu_uart_sim
```

Note: These commands are starting points. Adjust source lists if your simulator reports duplicate modules or if a testbench requires additional source files. The instruction-memory initialization file must also be available at the path expected by the RTL.

## Tools

- Verilog HDL
- AMD Xilinx Vivado 2025.2
- Icarus Verilog
- GTKWave

## Current Status

RTL simulation and Vivado synthesis/place-and-route have been performed. Board-specific constraints, bitstream generation, and physical FPGA validation remain future work.
