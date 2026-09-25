# Baud Rate Generator
Provides a reusable, parameterized baud-rate tick generator for synchronous serial communication.

The module generates a single-cycle `tick` at the selected baud interval and can be used to pace UART transmit/receive logic without creating a separate clock domain.

Operation
---------
The `baud_rate_gen` module counts master clock cycles up to a configured terminal value. When the counter reaches the terminal value, it produces a single-cycle tick pulse and resets the counter.

```text
clk     │ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ 
        └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ 
counter │ 0 │ 1 │ 2 │...│N-2│N-1│ 0 │ 1 │ 2 │ 3 │ 
        ───────────────────────────────────────── 
tick    │                   ┌───┐ 
        ────────────────────┘   └──────────────── 
                        1 clock cycle 
        ◄────── TICK_COUNT clock cycles ────────►
```

The output is intended to be used as a clock-enable strobe. The downstream logic continues to run from the primary system clock and performs its operation when `tick` is asserted.

Baud Rate Configuration
-----------------------
For a 16 MHz reference clock, the number of clock cycles required for one baud period is:

$$
TICK\_COUNT = \frac{F_{in}}{\text{Baud Rate}} = \frac{16,000,000}{\text{Baud Rate}}
$$

Since the result must be an integer number of clock cycles, the actual baud rate may differ slightly from the requested value.

### Preset Options:
The following presets are based on a 16 MHz reference clock:

| `SET_BAUD_RATE`        | Target Baud Rate   | Clock Cycles       | Actual Baud Rate | Error (%) |
|------------------------|--------------------|--------------------|------------------|-----------|
| ```4'd0```             | 4800               | 3333               | 4800.48          | +0.01%    |
| ```4'd1``` *(Default)* | 9600               | 1667               | 9598.08          | -0.02%    |
| ```4'd2```             | 14400              | 1111               | 14401.44         | +0.01%    |
| ```4'd3```             | 19200              | 834                | 19184.65         | -0.08%    |
| ```4'd4```             | 28800              | 556                | 28776.98         | -0.08%    |
| ```4'd5```             | 38400              | 417                | 38369.30         | -0.08%    |
| ```4'd6```             | 57600              | 278                | 57553.96         | -0.08%    |
| ```4'd7```             | 115200             | 139                | 115107.91        | -0.08%    |
| ```> 7``` (e.g. `833`) | Custom / Half-Baud | Direct cycle count | —                | —         |

Values greater than `7` are treated as a direct clock-cycle count. This allows the module to generate custom intervals that are not included in the preset table.

For example, a UART receiver can use approximately half of the 9600-baud interval for mid-bit sampling:

1667 / 2 ≈ 833 clock cycles

Therefore:
```verilog
.SET_BAUD_RATE(833)
```

generates a tick approximately halfway through a 9600-baud bit period.

Parameter
---------
- ```SET_BAUD_RATE``` (Default: ```4'd1```): Selects a predefined baud rate (`0`–`7`) or a direct clock-cycle count (`>7`).

Ports
-----
| Port         | Direction | Type | Description                                                 |
|--------------|-----------|------|-------------------------------------------------------------|
| ```clk```    | Input     | wire | Primary system clock.                                       |
| ```areset``` | Input     | wire | Active-high asynchronous reset. Resets the counter to zero. |
| ```tick```   | Output    | wire | Single-cycle strobe generated at the configured interval.   |

Example Instantiation
---------------------
### 1. Standard Baud Rate Transmitter Pacing
```verilog
wire baud_tick;
wire tx_busy;

baud_rate_gen #(
    .SET_BAUD_RATE(4'd1)  // 9600 baud at 16 MHz
) u_baud_rate_gen (
    .clk(clk_16mhz),
    .areset(~tx_busy),
    .tick(baud_tick)
);

always @(posedge clk_16mhz) begin
    if (baud_tick) begin
        // Perform next serial operation
    end
end
```

### 2. Custom Half-Baud Receiver Sampling
```verilog
wire half_baud_tick;
wire rx_start_timer;

baud_rate_gen #(
    .SET_BAUD_RATE(833)
) u_baud_half (
    .clk(clk_16mhz),
    .areset(~rx_start_timer),
    .tick(half_baud_tick)
);
```

Notes
-----
- The module should be clocked from the primary system clock.
- `tick` is a clock-enable strobe, not a clock signal. Use it inside an `always @(posedge clk)` block rather than as a clock source.
- The preset baud-rate values assume a **16 MHz** input clock. For other clock frequencies, use a direct clock-cycle count or add the required baud-rate calculation/presets.