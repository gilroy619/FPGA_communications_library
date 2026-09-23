# UART Transmitter
Provides a reusable, parameterized UART transmitter module with an example of how it can be used to transmit serial data from an FPGA to an external receiver.

Timing Diagram
--------------
A UART frame consists of a logic-low start bit, the data payload transmitted LSB first, an optional parity bit, and one or two logic-high stop bits.

```text
        Idle           Start                                                                 Stop
       (High)          (Low)                                                                (High)
          │              │        Data bits (LSB first)                           Parity      │
tx_pin ───┴──────────────┐        D0    D1    D2    D3    D4    D5    D6    D7   (optional)   ┌─────
                         │        │     │     │     │     │     │     │     │     │           │
                         └────────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴───────────┘
                         └1 baud ─┘
                             
                         Each subsequent field is held
                         for one baud period.
```

For the default 8N1 configuration:

```text
┌────────┬────┬────┬────┬────┬────┬────┬────┬────┬──────┐
│ Start  │ D0 │ D1 │ D2 │ D3 │ D4 │ D5 │ D6 │ D7 │ Stop │
│  1 bit │    │    │    │    │    │    │    │    │1 bit │
└────────┴────┴────┴────┴────┴────┴────┴────┴────┴──────┘
   Low    LSB                                MSB   High
```

Each bit occupies one baud period.

Operation
---------
The transmitter is implemented as a finite state machine (FSM) controlled by baud-rate timing ticks.

- **Idle (`STATE_IDLE`)** — Holds `tx_pin` high and `tx_busy` low. When `tx_start` is asserted, transmission begins immediately with the start bit.
- **Start (`STATE_START`)** — Holds the start bit low for one baud period.
- **Data (`STATE_DATA`)** — Transmits the data bits from LSB to MSB, one bit per baud period.
- **Parity (`STATE_PARITY`)** — When enabled, transmits the calculated odd or even parity bit for one baud period.
- **Stop (`STATE_STOP`)** — Holds the line high for the configured number of stop bits.
- **Cleanup (`STATE_CLEANUP`)** — Provides a clean transition back to the idle state after transmission is complete.

`tx_busy` remains high while a frame is being transmitted and is cleared when the final stop bit has completed.

Parameters
----------
| Parameter         | Default | Allowed Values                    | Description                                   |
| ----------------- | ------- | --------------------------------- | --------------------------------------------- |
| `NO_OF_STOP_BITS` | `1`     | `1`, `2`                          | Number of stop bits appended to each frame.   |
| `PARITY`          | `0`     | `0` (None), `1` (Odd), `2` (Even) | Parity mode.                                  |
| `DATA_BITS`       | `8`     | Integer                           | Number of payload bits transmitted per frame. |
| `BAUD_RATE`       | `4'd1`  | `4'd0` to `4'd7`                  | Selects the configured baud rate.             |

The available `BAUD_RATE` settings are:

| Value  | Baud Rate |
| ------ | --------- |
| `4'd0` | 4800      |
| `4'd1` | 9600      |
| `4'd2` | 14400     |
| `4'd3` | 19200     |
| `4'd4` | 28800     |
| `4'd5` | 38400     |
| `4'd6` | 57600     |
| `4'd7` | 115200    |

Ports
-----
| Port       | Direction | Description                                                     |
| ---------- | --------- | --------------------------------------------------------------- |
| `clk`      | Input     | System clock.                                                   |
| `areset`   | Input     | Active-high asynchronous reset.                                 |
| `tx_start` | Input     | Initiates transmission of the data on `data_in`.                |
| `data_in`  | Input     | Parallel data to be transmitted.                                |
| `tx_pin`   | Output    | UART serial output line.                                        |
| `tx_busy`  | Output    | High while transmitting; low when ready for a new transmission. |

Example Instantiation
---------------------
```verilog
wire uart_tx_line;
wire uart_busy;

reg send_trigger = 0;
reg [7:0] payload = 8'h41; // ASCII 'A'

uart_tx #(
    .NO_OF_STOP_BITS(1),     // 1 Stop bit
    .PARITY(0),              // No parity (8N1)
    .DATA_BITS(8),           // 8 data bits
    .BAUD_RATE(4'd1)         // 9600 baud
) u_uart_tx (
    .clk      (clk_16mhz),
    .areset   (1'b0),
    .tx_start (send_trigger),
    .data_in  (payload),
    .tx_pin   (uart_tx_line),
    .tx_busy  (uart_busy)
);
```

Example Setup
-------------
The included top-level project demonstrates transmitting the string `"Hello"` repeatedly over UART.

- **`top.v`** — Contains the message ROM and application FSM. The FSM sends each character and waits for `tx_busy` to clear before sending the next one.
- **`clk_tick_gen.v`** — Generates a periodic tick every 5 seconds to start a new message.
- **`baud_rate_gen.v`** — Generates timing ticks used by `uart_tx` to control serial bit timing.
- **`pins.pcf`** — Assigns the UART TX output and required TinyFPGA BX pins.

The example uses the following pins:

- `uart_tx_pin` → TinyFPGA BX pin **H2**
- `usb_pullup` → pin **A3**, pulled low to disable the onboard USB hardware
- `clk_16mhz` → pin **B2**, connected to the onboard 16 MHz oscillator

Notes
-----
- The default configuration is **8N1 at 9600 baud**.
- Ensure `tx_busy` is low before asserting `tx_start`. A `tx_start` request received while the transmitter is busy is ignored.
- The baud-rate generator uses integer clock division. At 16 MHz and 9600 baud, the resulting timing is approximately 1667 clock cycles per baud period.

Build and Upload
----------------
Navigate to this directory and run:

```bash
apio build
apio upload
```

Hardware Test
-------------
The transmitter was tested on a TinyFPGA BX with an ESP32 as the receiving device.

![UART TX hardware test](./images/uart_tx_hardware_test.jpeg)

Simulation
----------

A testbench is provided in `top_tb.v` to simulate the complete system and view the `"Hello"` transmission waveform in GTKWave.

### Simulation Parameter Adjustments

The hardware configuration uses human-scale timing, including a 5-second delay between messages. To avoid simulating 80 million clock cycles, temporarily change the following parameters in `top.v`:

| Instance        | Parameter    | Hardware      | Simulation      | Purpose                          |
| --------------- | ------------ | ------------- | --------------- | -------------------------------- |
| `u_clk_tick_5s` | `TICK_COUNT` | `80_000_000`  | `2`             | Starts transmission immediately. |
| `u_uart_tx`     | `BAUD_RATE`  | `4'd1` (9600) | `4'd7` (115200) | Reduces the transmission time.   |

```verilog
// In u_uart_tx:
.BAUD_RATE(4'd7)

// In u_clk_tick_5s:
.TICK_COUNT(2)
```

After making these changes, run:

```bash
apio sim
```
