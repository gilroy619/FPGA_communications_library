# I2C Slave
Provides a reusable, parameterized I2C (Inter-Integrated Circuit) Slave module with an example demonstrating multi-byte half-duplex communication and hardware validation on the TinyFPGA BX.

The included example demonstrates a 2-byte I2C write-then-read echo sequence, with the TinyFPGA BX acting as an I2C slave at 7-bit address `7'h55`. It can be tested using an external I2C master device such as an ESP32 (or another TinyFPGA BX running the I2C Master), or verified in simulation using the included behavioral master testbench.

Timing Diagram
--------------
I2C communication is driven by an external master, which generates the serial clock (`scl`) and initiates START and STOP conditions on the open-drain serial data line (`sda`). The slave synchronizes both lines into the local system clock domain, sampling incoming bits and the master's ACK/NACK on SCL rising edges, and updating `sda` (for slave ACKs and read data) on SCL falling edges.

```text
Single Bit Period (Slave Sampling & Shifting):

SCL   ───────┐               ┌───────────────┐
             └───────────────┘               └───────
             ↑               ↑               ↑
         Update SDA       Sample          Update SDA
        (ACK / TX bit)   (Addr / RX /    (Next TX bit /
                          Master ACK)     Release SDA)

I2C Transaction Frame:

  START    7-bit Addr    R/W    ACK    Data Byte (x N)    ACK/NACK    STOP
  [ S ] -> [ A6..A0 ] -> [W/R] -> [A] -> [ D7..D0 ] -> [ A / N ] -> [ P ]
```
A START (or Repeated START) condition is detected when `sda` falls while `scl` is high, and a STOP condition is detected when `sda` rises while `scl` is high.

Operation
---------
The I2C Slave synchronizes the external `scl` and `sda` signals into the local 16 MHz clock domain using 2-stage synchronizers (`sync_cdc`) and detects signal transitions with `edge_detector`.

- **Idle (`STATE_IDLE`)**: Keeps `sda` released high-Z and holds `slave_busy` low while waiting for a START condition (`sda` falling edge while `scl` is high).
- **Addressing (`STATE_ADDRESSING`)**: Samples the incoming 7-bit address and R/W bit MSB-first on each `scl` rising edge. If the 7-bit address matches `SLAVE_ADDRESS`, the slave asserts `slave_busy`, latches `read_write_mode` (`0` = Write, `1` = Read), clears `rx_data` for writes or captures `tx_data` for reads, and moves to `STATE_ADDRESS_ACK`. On an address mismatch, it transitions to `STATE_WAIT_STOP` so the transaction is ignored (NACKed).
- **Address ACK (`STATE_ADDRESS_ACK`)**: Pulls `sda` low on the falling edge of the eighth clock to drive ACK for the ninth clock pulse. On the following falling edge, either releases `sda` and enters `STATE_DATA_RX` (for writes), or drives the MSB of `tx_data` and enters `STATE_DATA_TX` (for reads).
- **Data Receive (`STATE_DATA_RX`)**: For master writes, samples incoming data bits MSB-first on each `scl` rising edge into the receive buffer. After 8 bits, increments `byte_number` and moves to `STATE_DATA_RX_ACK`.
- **Data Receive ACK (`STATE_DATA_RX_ACK`)**: Pulls `sda` low for the ninth clock pulse to acknowledge the received byte, then releases `sda`. Continues receiving until all `NO_OF_DATA_BYTES` bytes have been collected, then transitions to `STATE_WAIT_STOP`.
- **Data Transmit (`STATE_DATA_TX`)**: For master reads, shifts out data bits MSB-first on each `scl` falling edge. After 8 bits have been clocked out, releases `sda`, increments `byte_number`, and moves to `STATE_DATA_TX_ACK`.
- **Data Transmit ACK (`STATE_DATA_TX_ACK`)**: Samples the master's ACK (`0`) or NACK (`1`) on the ninth `scl` rising edge. On the falling edge, if the master sent ACK and more bytes remain, loads the MSB of the next byte and returns to `STATE_DATA_TX`; otherwise releases `sda` and enters `STATE_WAIT_STOP`.
- **Wait for Stop (`STATE_WAIT_STOP`)**: Keeps `sda` released until a STOP or Repeated START condition ends the transaction.
- **START / Repeated START & STOP Handling**: Detects STOP and Repeated START conditions asynchronously to the transaction FSM. A STOP completes the transaction, while a Repeated START finalizes the current transfer and prepares the slave to receive the next address. `transaction_success` asserts if all expected bytes were transferred cleanly.

Parameters
----------
| Parameter          | Default | Allowed Values | Description                                                                            |
|--------------------|---------|----------------|----------------------------------------------------------------------------------------|
| `NO_OF_DATA_BYTES` | `1`     | $\ge 1$        | Number of data bytes transferred per transaction, for either read or write operations. |
| `SLAVE_ADDRESS`    | `7'h55` | 7-bit value    | 7-bit I2C address assigned to this slave device.                                       |

Ports
-----
| Port                  | Direction | Type | Description                                                               |
|-----------------------|-----------|------|---------------------------------------------------------------------------|
| `clk`                 | Input     | wire | Primary system clock (16 MHz on TinyFPGA BX).                             |
| `areset`              | Input     | wire | Active-high asynchronous reset.                                           |
| `slave_busy`          | Output    | wire | High while an addressed transaction is actively in progress.              |
| `read_write_mode`     | Output    | wire | Latched R/W bit of the current/last transfer (`0` = Write, `1` = Read).   |
| `transaction_success` | Output    | wire | High when an addressed transaction completes with all expected bytes.     |
| `scl`                 | Input     | wire | I2C serial clock driven by the external master.                           |
| `sda`                 | Inout     | wire | Open-drain I2C serial data line.                                          |
| `tx_data`             | Input     | wire | Parallel data to transmit on a master read (`8*NO_OF_DATA_BYTES` bits).   |
| `rx_data`             | Output    | wire | Parallel data received on a master write (`8*NO_OF_DATA_BYTES` bits).     |
| `byte_number`         | Output    | wire | Count of data bytes transferred in the current transaction.               |

Example Instantiation
---------------------
```verilog
wire [15:0] rx_word;
reg  [15:0] tx_word = 16'h0000;
wire        i2c_busy;
wire        rw_mode;
wire        tx_ok;

i2c_slave #(
    .NO_OF_DATA_BYTES(2),      // 2-byte transfer (16 bits)
    .SLAVE_ADDRESS   (7'h55)   // 7-bit slave address
) u_i2c_slave (
    .clk                (clk_16mhz),
    .areset             (1'b0),
    .slave_busy         (i2c_busy),
    .read_write_mode    (rw_mode),
    .transaction_success(tx_ok),
    .scl                (i2c_scl),
    .sda                (i2c_sda),
    .tx_data            (tx_word),
    .rx_data            (rx_word),
    .byte_number        ()
);
```

Example Setup
-------------
The top-level project ([`top.v`](./top.v)) demonstrates the TinyFPGA BX acting as an I2C slave at address `7'h55`, storing a 2-byte write payload from an external master and sending it back on a subsequent read request:
- **`top.v`** - Monitors `slave_busy`, `read_write_mode`, and `transaction_success`, latches the 2 received bytes into `stored_data` after a successful write so they are echoed back on the next read, and illuminates `onboard_led` for 1 second on each successful transfer.
- **`i2c_slave.v`** - Implements the parameterized I2C Slave FSM and open-drain `sda` driver.
- **`sync_cdc.v`** - Provides 2-stage flip-flop synchronization for the asynchronous external `scl` and `sda` lines.
- **`edge_detector.v`** - Generates single-cycle rising and falling edge strobes on synchronized `scl` and `sda`.
- **`clk_tick_gen.v`** - Generates a 1-second hold timer so the onboard LED remains clearly visible after each valid transfer.
- **`pins.pcf`** - Maps the I2C slave signals to physical TinyFPGA BX pins:
  - `i2c_scl` → **H1**.
  - `i2c_sda` → **J1**.
  - `onboard_led` → **B3**.
  - `usb_pullup` → **A3**.
  - `clk_16mhz` → **B2**.

Notes
-----
- **CDC Synchronization & SCL Frequency:** External `scl` and `sda` pass through 2-stage synchronizers (`sync_cdc`), with `edge_detector` generating single-cycle transition strobes. This introduces approximately 2–3 system clock cycles of detection latency (~125–187.5 ns at 16 MHz). The implementation supports Standard Mode (100 kbps), Fast Mode (400 kbps), and Fast Mode Plus (1 Mbps).
- **Open-drain bus:** `sda` is driven strictly open-drain (`1'b0` to pull low, `1'bZ` to release high), and `scl` is input-only. External pull-up resistors (typically **4.7 kΩ** to 3.3 V) are required on both `scl` and `sda` on hardware.
- **Repeated START support:** Both `STOP + START` and Repeated START (`Sr`) transactions are supported. If a master issues a Repeated START immediately after writing data, the write phase is finalized cleanly before the read address phase latches `tx_data`.
- **MSB-first & half-duplex operation:** Address and data bytes are transferred MSB-first. Each transaction is either a write (`read_write_mode = 0`) or a read (`read_write_mode = 1`). `rx_data` and `transaction_success` remain stable while idle until updated by a subsequent transaction or `areset`.
- **No clock stretching:** This module does not drive `scl` low to perform slave clock stretching.
- The TinyFPGA BX uses 3.3 V logic levels, which are directly compatible with typical ESP32 GPIO levels. Always connect the grounds of the two devices together.

Build and Upload
----------------
Navigate to this directory and run:

```bash
apio build
apio upload
```

Hardware Test
-------------
The FPGA I2C Slave can be connected directly to an external I2C master such as an ESP32 (or another TinyFPGA BX running [`i2c/master`](../master)):

| TinyFPGA BX Pin | ESP32 Pin       | Function                           |
|-----------------|-----------------|------------------------------------|
| **H1**          | `GPIO 22` (SCL) | SCL (with 4.7 kΩ pull-up to 3.3 V) |
| **J1**          | `GPIO 21` (SDA) | SDA (with 4.7 kΩ pull-up to 3.3 V) |
| **GND**         | `GND`           | Common Ground                      |

Configure the ESP32 as an I2C master (for example, at 100 kHz) targeting 7-bit slave address `0x55`. When the ESP32 writes 2 bytes (`16'hAF0F`: `0xAF`, `0x0F`) and then reads 2 bytes back, the TinyFPGA BX stores the received word, echoes `16'hAF0F` back to the ESP32 on the read transaction, and illuminates the onboard LED for 1 second upon each valid transfer.

The image below shows the system in action.
![I2C Slave demo](./images/i2c_slave_demo.jpeg)

Simulation
----------
A testbench is provided in [`top_tb.v`](./top_tb.v) with a behavioral open-drain I2C master and simulated pull-up resistors to observe:
- `i2c_scl`
- `i2c_sda`
- `onboard_led`

The testbench automatically runs four scenarios at 100 kbps:
1. A 2-byte write (`16'hAF0F`) to address `7'h55` followed by STOP.
2. A 2-byte read back from address `7'h55`, verifying the echoed payload (`16'hAF0F`).
3. A write to an unmatched address (`7'h3C`), verifying the slave responds with NACK.
4. A repeated START write (`16'hA585`) followed immediately by a read without an intervening STOP, verifying the updated echo payload.

### Simulation Parameter Adjustments
The testbench runs directly with the default 2-byte hardware configuration (`NO_OF_BYTES = 2`). To observe `onboard_led` turning back off within the simulation window or test faster I2C bus speeds, you can optionally adjust the parameters below:

| File       | Parameter    | Hardware Demo | Simulation    | Purpose                                                   |
|------------|--------------|---------------|---------------|-----------------------------------------------------------|
| `top.v`    | `TICK_COUNT` | `16_000_000`  | `200`         | Shorten the LED hold duration so it clears in simulation. |
| `top_tb.v` | `Q_PERIOD`   | `2500`        | `625` / `250` | Simulate Fast Mode (400 kbps) or Fast Mode+ (1 Mbps).     |

For example:
```verilog
// In top.v (u_clk_tick_1s):
.TICK_COUNT(200)

// In top_tb.v (optional bus speed test):
localparam integer Q_PERIOD = 625;  // 2500 = 100k, 625 = 400k, 250 = 1M
```

To run the simulation, execute:

```bash
apio sim
```

Remember to restore the hardware values before building and uploading the design.
