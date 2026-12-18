# Architecture Overview

## Top-Level Module

`Single_Cycle_top` is the processor integration module.

Top-level ports:
- `clk`: processor clock
- `rst`: active-low reset
- `ext_irq`: external interrupt input
- `uart_rx`: UART serial receive input
- `uart_tx`: UART serial transmit output

## Processor Datapath

The top module connects:
1. ProgramCounter
2. Instr_Mem
3. Register file
4. Sign_Extend
5. ALU and ALU decoder
6. Main decoder
7. PC_Adder
8. Data_Memory

The datapath includes instruction decoding, ALU execution, register writeback, load/store access, and next-PC selection.

## Control and Exceptions

The design also includes:
- CSR bank for control and status registers.
- Trap_Controller for trap redirection and machine return handling.
- External interrupt synchronization using two sequential stages.
- Instruction validity, memory alignment, memory range, and branch-target alignment checks.

## UART Peripheral

`UART_MMIO` is connected to the processor's ALU address, load/store controls, and register data bus.

The UART peripheral provides memory-mapped transmit, receive, and status registers. It connects to the UART transmitter, receiver, and baud-rate generator.

## Source Modules

The synthesizable modules are located in `rtl/`. The testbench files are located in `testbench/`.

See `memory_map.md` for the UART register map.
