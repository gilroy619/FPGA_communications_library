# I2C
Reusable, parameterized I2C (Inter-Integrated Circuit) modules and hardware examples for synchronous two-wire serial communication between the FPGA and external devices.

## Modules
- **master** — I2C Master that generates the open-drain serial clock (`scl`), START/STOP conditions, and 7-bit addressing while performing half-duplex write and read transfers. Supports Standard Mode (100 kbps), Fast Mode (400 kbps), and Fast Mode Plus (1 Mbps) with configurable transfer lengths. The included top-level example periodically writes a 2-byte test payload and reads it back from an external I2C slave such as an ESP32, illuminating the onboard LED for 1 second when the received payload matches.
- **slave** — I2C Slave that synchronizes external `scl` and `sda` signals into the local clock domain using 2-stage CDC synchronizers and edge detection. Supports 7-bit addressing, configurable multi-byte write and read transfers, open-drain `sda` control, and Repeated START handling. The included top-level example stores a 2-byte write payload from an external I2C master (such as an ESP32 or another TinyFPGA BX) and sends it back on a subsequent read request. The onboard LED illuminates for 1 second upon each successful transfer.

## Project Structure
Each subdirectory contains a complete, self-contained Apio project:
- `i2c_master.v` / `i2c_slave.v` — Core reusable, parameterized I2C module.
- `top.v` — Top-level design demonstrating the module on physical hardware.
- `top_tb.v` — Testbench for functional verification and waveform inspection.
- `pins.pcf` — Pin constraints for the TinyFPGA BX.
- `apio.ini` — Apio project configuration.
- `README.md` — Detailed module documentation, timing diagrams, port descriptions, and hardware setup.

Additional supporting modules are included where required by the implementation, such as:
- `clk_tick_gen.v` — Generates periodic clock-enable ticks.
- `i2c_tick_gen.v` — Selects the clock divider for the configured I2C speed mode.
- `serial_phase_tick_gen.v` — Shared timing module that generates four evenly spaced phase strobes across a configurable period.
- `sync_cdc.v` — Synchronizes asynchronous external signals into the local clock domain.
- `edge_detector.v` — Detects transitions on synchronized signals.

## Default Configuration
Both modules default to **7-bit addressing (`7'h55`)** with **2 data bytes** per transfer. The master additionally defaults to Standard Mode (100 kbps).

- MSB-first serial bit order
- Half-duplex, open-drain operation (requires external pull-up resistors, typically 4.7 kΩ to 3.3 V, on `scl` and `sda`)
- `i2c_master` supports Standard Mode (100 kbps), Fast Mode (400 kbps), and Fast Mode Plus (1 Mbps)

The modules are designed for use with the TinyFPGA BX 16 MHz system clock, but their configurable parameters allow them to be adapted to other supported clock speeds, slave addresses, and transfer configurations.
