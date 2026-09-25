# UART
Reusable, parameterized UART (Universal Asynchronous Receiver-Transmitter) modules and hardware examples for serial communication between the FPGA and external devices.

## Modules
- **tx** — Serial transmitter that converts parallel data into UART serial frames with configurable baud rate, data width, parity, and stop bits. The included top-level example periodically transmits a text string.
- **rx** — Serial receiver that synchronizes the incoming signal and samples the received bits near the center of each bit period. Supports configurable data width, parity checking, and framing checks. The included top-level example receives serial data from an external device such as an ESP32 and uses the received data to control external LEDs.

## Project Structure
Each subdirectory contains a complete, self-contained Apio project:
- ```uart_tx.v``` / ```uart_rx.v``` — Core reusable, parameterized UART module.
- ```top.v``` — Top-level design demonstrating the module on physical hardware.
- ```pins.pcf``` — Pin constraints for the TinyFPGA BX.
- ```apio.ini``` — Apio project configuration.
- ```README.md``` — Detailed module documentation, timing diagrams, port descriptions, and hardware setup.

Additional supporting modules, such as baud-rate generators, are included where required by the implementation

## Default Configuration
Both modules default to standard **8N1** framing at **9600 baud** by default:
- 8 Data bits
- No parity
- 1 Stop bit

The modules are designed for use with the TinyFPGA BX 16 MHz system clock, but their configurable parameters allow them to be adapted to other supported configurations.