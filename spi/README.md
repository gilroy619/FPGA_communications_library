# SPI
Reusable, parameterized SPI (Serial Peripheral Interface) modules and hardware examples for synchronous serial communication between the FPGA and external devices.

## Modules
- **master** — SPI Master that generates the serial clock (`sclk`) and chip select (`spi_cs`), while transmitting and receiving data simultaneously. Supports all four SPI modes, configurable transfer lengths, and selectable clock frequency. The included top-level example transmits a test payload and can be verified using either a simple loopback connection or an external SPI device such as an ESP32.
- **slave** — SPI Slave that synchronizes external SPI signals into the local clock domain using 2-stage CDC synchronizers and edge detection. Supports all four SPI modes and configurable transfer lengths for full-duplex communication. The included top-level example exchanges data with an external SPI master, such as an ESP32, and illuminates the onboard LED when the received payload is validated.

## Project Structure
Each subdirectory contains a complete, self-contained Apio project:
- `spi_master.v` / `spi_slave.v` — Core reusable, parameterized SPI module.
- `top.v` — Top-level design demonstrating the module on physical hardware.
- `top_tb.v` — Testbench for functional verification and waveform inspection.
- `pins.pcf` — Pin constraints for the TinyFPGA BX.
- `apio.ini` — Apio project configuration.
- `README.md` — Detailed module documentation, timing diagrams, port descriptions, and hardware setup.

Additional supporting modules are included where required by the implementation, such as:
- `clk_tick_gen.v` — Generates periodic clock-enable ticks.
- `spi_tick_gen.v` — Generates the timing strobes used to control SPI clock transitions.
- `sync_cdc.v` — Synchronizes asynchronous external signals into the local clock domain.
- `edge_detector.v` — Detects transitions on synchronized signals.

## Default Configuration
Both modules default to standard **SPI Mode 0** (CPOL=0, CPHA=0) with **1 byte** per transfer:
- Mode 0 (Clock Polarity CPOL = 0, Clock Phase CPHA = 0)
- MSB-first serial bit order
- Full-duplex operation

The modules are designed for use with the TinyFPGA BX 16MHz system clock, but their configurable parameters allow them to be adapted to other supported clock speeds and transfer configurations.
