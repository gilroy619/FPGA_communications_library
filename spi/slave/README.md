# SPI Slave
Provides a reusable, parameterized SPI (Serial Peripheral Interface) Slave module with an example demonstrating multi-byte full-duplex communication and hardware validation on the TinyFPGA BX.

The included example demonstrates a 2-byte SPI transfer on the TinyFPGA BX acting as an SPI slave device and communicating with an external SPI master, such as an ESP32.

Timing Diagram
--------------
SPI communication is driven by an external master, which provides the serial clock (`sclk`) and active-low chip select (`spi_cs`). The timing relationship between the clock and data lines is governed by Clock Polarity (CPOL) and Clock Phase (CPHA):

```text
For SPI Mode 0 (CPOL=0, CPHA=0):

            <-------------------- 1 byte ---------------------->
CS     ────┐                                                   ┌──── 
           └────────────────────────────────────────........───┘ 
SCLK   ────┐      ┌───────┐      ┌───────┐      ┌─── 
           └──────┘       └──────┘       └──────┘   ........ 
           ↑      ↓       ↑      ↓       ↑      ↓
        Sample  Shift  Sample  Shift  Sample  Shift
          D7             D6             D5
```

For all SPI modes, the slave pre-drives the first MISO 
bit (MSB) as soon as CS is asserted low in `STATE_LOAD_REG`, before the first serial clock edge.

Operation
---------
The SPI Slave synchronizes the external SPI signals (`cs`, `sclk`, `mosi`) into the local 16 MHz clock domain using 2-stage synchronizers (`sync_cdc`) and detects signal transitions using (`edge_detector`).

- **Idle (`STATE_IDLE`)**: Waits for the master to assert `cs` low. `slave_busy` remains low and `miso` is held low. When a falling edge on `cs` is detected, the FSM transitions to `STATE_LOAD_REG` and asserts `slave_busy`.
- **Register Load (`STATE_LOAD_REG`)**: Latches `tx_data` into the internal transmit shift register and immediately drives the first data bit (MSB) onto `miso` upon CS assertion across all modes.
- **Transfer (`STATE_TRANSFER`)**:
  - **CPHA = 0**: MOSI is sampled on the leading edge of SCLK and MISO is shifted on the trailing edge.
  - **CPHA = 1**: MISO is shifted on the leading edge of SCLK and MOSI is sampled on the trailing edge.
  - Both operations proceed simultaneously until all $8 \times \text{NO\_OF\_BYTES}$ bits have been transferred, or until the master deasserts CS high.
- **Completion (`STATE_DONE`)**: Clears `slave_busy`, pulses `tx_done` and `rx_done` high, holds the received word stable on `rx_data`, and returns to `STATE_IDLE`.

Parameters
----------
| Parameter     | Default | Allowed Values     | Description                                |
|---------------|---------|--------------------|--------------------------------------------|
| `SPI_MODE`    | `0`     | `0`, `1`, `2`, `3` | Standard SPI mode defining CPOL and CPHA.  |
| `NO_OF_BYTES` | `1`     | $\ge 1$            | Number of bytes exchanged per transaction. |

Ports
-----
| Port          | Direction | Type | Description                                            |
|---------------|-----------|------|--------------------------------------------------------|
| `clk`         | Input     | wire | Primary system clock (16 MHz on TinyFPGA BX).          |
| `areset`      | Input     | wire | Active-high asynchronous reset.                        |
| `slave_busy`  | Output    | wire | High while an SPI transaction is actively in progress. |
| `cs`          | Input     | wire | Active-low Chip Select from master.                    |
| `sclk`        | Input     | wire | Serial clock from the master.                          |
| `mosi`        | Input     | wire | Master Out Slave In serial data from master.           |
| `miso`        | Output    | reg  | Master In Slave Out serial data to master.             |
| `tx_data`     | Input     | wire | Parallel data to transmit.                             |
| `tx_done`     | Output    | wire | Pulses high upon completion of transmission.           |
| `rx_data`     | Output    | wire | Parallel data received from the master.                |
| `rx_done`     | Output    | wire | Pulses high upon completion of reception.              |
| `byte_number` | Output    | wire | Index of the byte currently being transferred.         |

Example Instantiation
---------------------
```verilog
wire [15:0] rx_word;
wire        slave_busy;
wire        transfer_done;
reg  [15:0] tx_word = 16'hAF0F;

spi_slave #(
    .SPI_MODE(0),         // Mode 0 (CPOL=0, CPHA=0)
    .NO_OF_BYTES(2)       // 2-byte transfer (16 bits)
) u_spi_slave (
    .clk        (clk_16mhz),
    .areset     (1'b0),
    .slave_busy (slave_busy),
    .cs         (spi_cs),
    .sclk       (sclk),
    .mosi       (spi_mosi),
    .miso       (spi_miso),
    .tx_data    (tx_word),
    .tx_done    (transfer_done),
    .rx_data    (rx_word),
    .rx_done    (),
    .byte_number()
);
```

Example Setup
-------------
The top-level project ([`top.v`](./top.v)) demonstrates the SPI Slave receiving data from an external SPI master, such as an ESP32, and responding with `16'hAF0F`:
- **`top.v`**: Manages the slave transaction, provides `TEST_PAYLOAD` (`16'hAF0F`) for transmission, and compares the received payload. If the received word matches `TEST_PAYLOAD`, the onboard LED lights up.
- **`edge_detector.v`**: Detects transitions on synchronized SCLK and CS lines.
- **`sync_cdc.v`**: Provides 2-stage flip-flop synchronization for the asynchronous external `cs`, `sclk`, and `mosi` signals.
- **`pins.pcf`**: Maps the SPI slave signals to physical TinyFPGA BX pins:
  - `spi_cs` → **G2**.
  - `sclk` → **H1**.
  - `spi_mosi` → **J1**.
  - `spi_miso` → **H2**.
  - `onboard_led` → **B3**.
  - `usb_pullup` → **A3**.
  - `clk_16mhz` → **B2**.

SPI Modes
---------
| Mode  | CPOL | CPHA | Idle SCLK | Leading Edge | Trailing Edge |
|-------|------|------|-----------|--------------|---------------|
| **0** | 0    | 0    | Low       | Sample       | Shift         |
| **1** | 0    | 1    | Low       | Shift        | Sample        |
| **2** | 1    | 0    | High      | Sample       | Shift         |
| **3** | 1    | 1    | High      | Shift        | Sample        |

Notes
-----
- External `cs`, `sclk`, and `mosi` signals pass through 2-stage synchronizers (`sync_cdc`) before edge detection and sampling. This reduces the risk of metastability when bringing the asynchronous SPI signals into the 16 MHz system clock domain.
- **MSB Pre-driving & CDC Latency**: Passing external SCLK through 2-stage synchronizers and an edge detector introduces a 2–3 system clock cycle delays before the FPGA recognizes an SCLK edge. To prevent the master from sampling a stale or uninitialized line on the first clock pulse, `miso` is pre-driven with the MSB as soon as `cs` is asserted low in `STATE_LOAD_REG` across all SPI modes.
- **SCLK Frequency**: Because SCLK is oversampled by the 16 MHz system clock through the CDC synchronizers and edge detectors, the SPI clock should be kept significantly below the system clock frequency. For reliable operation with this implementation, an SCLK of approximately 2–4 MHz or lower is recommended.
- **MSB-first transmission**: Data is transmitted starting with the most significant bit.
- **Full-duplex operation**: Transmission and reception occur simultaneously.
- The TinyFPGA BX operates at 3.3 V logic levels, which are directly compatible with ESP32 GPIO logic levels. Always connect the grounds of both boards together.

Build and Upload
----------------
Navigate to this directory and run:

```bash
apio build
apio upload
```

Hardware Test
-------------
The FPGA SPI Slave can be connected directly to an external SPI master such as an ESP32:

| TinyFPGA BX Pin | ESP32 Pin | Function      |
|-----------------|-----------|---------------|
| **G2**          | `GPIO 15` | CS            |
| **H1**          | `GPIO 14` | SCLK          |
| **J1**          | `GPIO 13` | MOSI          |
| **H2**          | `GPIO 12` | MISO          |
| **GND**         | `GND`     | Common Ground |

Configure the ESP32 as an SPI master using Mode 0, or another mode matching the `SPI_MODE` parameter. 

When the ESP32 transmits `16'hAF0F` (2 bytes: `0xAF`, `0x0F`), the TinyFPGA BX receives the word, verifies the payload, and turns the onboard LED on. Simultaneously, the ESP32 receives `16'hAF0F` from the FPGA on MISO. 

A hardware demonstration is shown below.

![SPI Slave demo](./images/spi_slave_demo.jpeg)


Simulation
----------
A testbench is provided in [`top_tb.v`](./top_tb.v) to simulate an external SPI master transmitting 1 byte (`8'hA5`) to the FPGA slave and observing:
- `spi_cs`
- `sclk`
- `spi_mosi`
- `spi_miso`
- `onboard_led`

### Simulation Parameter Adjustments
To test a single-byte transfer or verify different SPI modes in simulation, update the parameters in [`top.v`](./top.v) and [`top_tb.v`](./top_tb.v):

| File       | Parameter     | Hardware Demo | Simulation            | Purpose                              |
|------------|---------------|---------------|-----------------------|--------------------------------------|
| `top.v`    | `NO_OF_BYTES` | `2`           | `1`                   | Test single-byte transfer (`8'hA5`). |
| `top.v`    | `SPI_MODE`    | `0`           | `0`, `1`, `2`, or `3` | Selects SPI mode to test.            |
| `top_tb.v` | `SPI_MODE`    | `0`           | `0`, `1`, `2`, or `3` | Match the SPI mode in `top.v`.       |

For example:
```verilog
// In top.v:
localparam NO_OF_BYTES = 1;

// In top.v u_spi_slave:
.SPI_MODE(0)  // Change to 0, 1, 2, or 3 as desired

// In top_tb.v:
localparam integer SPI_MODE = 0;  // Match the SPI_MODE in top.v
```

After updating these parameters, run:

```bash
apio sim
```

Remember to restore the hardware values before building and uploading the design.
