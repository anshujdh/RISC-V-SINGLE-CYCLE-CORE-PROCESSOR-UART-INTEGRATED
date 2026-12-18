# UART Memory Map

## Address Decode

The top-level RTL selects the UART region using:

`ALU_Result[31:5] == 27'h80`

This corresponds to the address range:

`0x00001000–0x0000101F`

## Registers

| Register | Address | Offset | Access |
|---|---:|---:|---|
| TXDATA | 0x00001000 | 0x00 | Write |
| RXDATA | 0x00001004 | 0x04 | Read |
| STATUS | 0x00001008 | 0x08 | Read |

### TXDATA

Writing data to TXDATA requests UART transmission. The transmitter accepts a write when it is idle.

### RXDATA

Reading RXDATA retrieves received data. The RTL clears the receiver-ready indication when RXDATA is read.

### STATUS

The status register exposes UART state to software, including receive availability and transmit readiness as implemented by the peripheral.

For exact bit assignments, refer to `rtl/UART_MMIO.v`.
