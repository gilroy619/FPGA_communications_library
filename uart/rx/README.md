# UART Receiver
Provides a reusable, parameterized UART receiver module with an example of receiving serial data from an external transmitter and using the received bytes to control LEDs on the TinyFPGA BX.

Timing Diagram
--------------
Standard UART transmits serial frames starting with a logic-low start bit, followed by data bits (LSB first), an optional parity bit, and one or two logic-high stop bits.

The receiver first detects the falling edge of the start bit, waits approximately half a baud period, and verifies that the line is still low. It then samples each subsequent bit at approximately the middle of its bit period.

```text
        Idle         Start                                                               Stop
       (High)        (Low)                                                              (High)
          │            │        Data bits (LSB first)                         Parity      │
rx_pin ───┴────────────┐        D0    D1    D2    D3    D4    D5    D6    D7  (optional)  ┌─────
                       │        │     │     │     │     │     │     │     │     │         │
                       └────────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────────┘
                       ◄0.5►◄────────────── 1.0 Baud Period Each ───────────────►
                           ▲       ▲     ▲     ▲     ▲     ▲     ▲     ▲     ▲       ▲       ▲
                           └────── Mid-Bit Sampling Points (at 50% of each bit cell) ────────┘
```

For the default 8N1 configuration:

```text
┌────────┬────┬────┬────┬────┬────┬────┬────┬────┬──────┐
│ Start  │ D0 │ D1 │ D2 │ D3 │ D4 │ D5 │ D6 │ D7 │ Stop │
│  1 bit │    │    │    │    │    │    │    │    │1 bit │
└────────┴────┴────┴────┴────┴────┴────┴────┴────┴──────┘
   Low    LSB                                MSB   High
```

Operation
---------
The receiver synchronizes the asynchronous serial input and uses baud-rate timing to sample each bit near the middle of its bit period.

- **2-Stage Input Synchronizer**: The asynchronous `rx_pin` input is passed through two flip-flops (`rx_sync_0` and `rx_sync_1`) before being used by the receiver logic.
- **Idle (`STATE_IDLE`)**: Monitors the synchronized input for a low level indicating the beginning of a potential start bit.
- **Start Bit Verification (`STATE_START`)**: WWaits approximately half a baud period and checks that the input is still low. If it is, reception begins. Otherwise, the detected transition is treated as a glitch and the receiver returns to `STATE_IDLE`.
- **Data Bits (`STATE_DATA`)**: Samples each data bit once per baud period, beginning with the least significant bit (`D0`) and continuing through the most significant bit.
- **Parity (`STATE_PARITY`)**: If parity is enabled, samples the parity bit and compares it against the calculated parity of the received data. A mismatch sets `rx_error`.
- **Stop Bit (`STATE_STOP`)**: Samples each configured stop bit and checks that the line is high. A low stop bit sets `rx_error`, indicating a framing error. After the final stop bit, the received data is transferred to `data_out`, and `rx_done` is asserted.
- **Cleanup (`STATE_CLEANUP`)**: Clears the `rx_done` strobe and returns the receiver to `STATE_IDLE`.

Parameters
----------
| Parameter         | Default | Allowed Values                    | Description                                   |
| ----------------- | ------- | --------------------------------- | --------------------------------------------- |
| `NO_OF_STOP_BITS` | `1`     | `1`, `2`                          | Number of stop bits expected in each frame.   |
| `PARITY`          | `0`     | `0` (None), `1` (Odd), `2` (Even) | Parity mode used for verification.            |
| `DATA_BITS`       | `8`     | Integer                           | Number of payload bits received per frame.    |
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

| Port       | Direction | Description                                                                   |
| ---------- | --------- | ----------------------------------------------------------------------------- |
| `clk`      | Input     | System clock.                                                                 |
| `areset`   | Input     | Active-high asynchronous reset.                                               |
| `rx_pin`   | Input     | Asynchronous serial input from the external transmitter.                      |
| `rx_busy`  | Output    | High while a valid UART frame is being received.                              |
| `rx_error` | Output    | High if a parity mismatch or framing error has been detected.                 |
| `data_out` | Output    | Most recently received data byte.                                             |
| `rx_done`  | Output    | Single-clock-cycle strobe indicating that a complete frame has been received. |

Example Instantiation
---------------------
```verilog
wire [7:0] rx_payload;
wire rx_ready;
wire rx_in_progress;
wire rx_err;

uart_rx #(
    .NO_OF_STOP_BITS(1),     // 1 Stop bit
    .PARITY(0),              // No parity (8N1)
    .DATA_BITS(8),           // 8 data bits
    .BAUD_RATE(4'd1)         // 9600 baud
) u_uart_rx (
    .clk     (clk_16mhz),
    .areset  (1'b0),
    .rx_pin  (uart_rx_pin),
    .rx_busy (rx_in_progress),
    .rx_error(rx_err),
    .data_out(rx_payload),
    .rx_done (rx_ready)
);

// Process received byte on the completion strobe
always @(posedge clk_16mhz) begin
    if (rx_ready && !rx_err) begin
        // Process rx_payload here
    end
end
```

Example Setup
-------------
The included top-level project demonstrates receiving bytes from an external transmitter such as an ESP32 or USB-to-UART adapter and using the received data to control four LEDs.

- **`top.v`** - Instantiates `uart_rx` and updates the LED outputs whenever `rx_done` is asserted.
  - Sending `'1'` (ASCII `0x31` or `0x01`) turns on LED 1.
  - Sending `'2'` (ASCII `0x32` or `0x02`) turns on LED 2.
  - Sending `'3'` (ASCII `0x33` or `0x03`) turns on LED 3.
  - Sending `'4'` (ASCII `0x34` or `0x04`) turns on LED 4.
  - Sending `'0'` (ASCII `0x30` or `0x00`) turns off all LEDs.
  - Any other byte displays its lower four bits across the LEDs.
- **`baud_rate_gen.v`** - Generates the timing ticks used internally by `uart_rx` for start-bit verification and data sampling.
- **`pins.pcf`** - Maps the UART input, LEDs, clock, and USB pull-up control to TinyFPGA BX pins.

The example uses the following pins:
- `uart_rx_pin` → TinyFPGA BX **J1**
- `leds[0]` → **B7**
- `leds[1]` → **A7**
- `leds[2]` → **B6**
- `leds[3]` → **A6**
- `usb_pullup` → **A3**
- `clk_16mhz` → **B2**

Notes
-----
- The default configuration uses standard 8N1 framing at 9600 baud.
- `rx_pin` is asynchronous to the FPGA clock and is therefore synchronized internally using a two-stage synchronizer.
- The receiver verifies the start bit before accepting a frame, which helps reject short low-level glitches on the input.
- `rx_done` is a single-clock-cycle strobe. Downstream logic should use it as a clock-enable condition rather than as a clock.
- `data_out` retains the most recently received value until another frame is successfully received.
- `rx_error` remains asserted after a detected parity or framing error until the next frame begins or the module is reset.

Build and Upload
----------------
Navigate to this directory and run:

```bash
apio build
apio upload
```

Hardware Test
-------------

The design was validated by communicating with an ESP32 microcontroller.

### Wiring Connections

| TinyFPGA BX Pin | Connected To                       | Description                    |
|-----------------|------------------------------------|--------------------------------|
| **J1**          | ESP32 TX pin (e.g. GPIO 17 or TX0) | Serial data from ESP32 to FPGA |
| **GND**         | ESP32 GND                          | Common ground reference        |
| **B7**          | External LED 1 (via 330Ω resistor) | Indicates selection '1'        |
| **A7**          | External LED 2 (via 330Ω resistor) | Indicates selection '2'        |
| **B6**          | External LED 3 (via 330Ω resistor) | Indicates selection '3'        |
| **A6**          | External LED 4 (via 330Ω resistor) | Indicates selection '4'        |

Both the TinyFPGA BX and ESP32 use 3.3 V logic levels. Connect the transmitter ground and FPGA ground together.

![UART RX hardware test](./images/uart_rx_hardware_test.gif)
