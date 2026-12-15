# Serial Phase Tick Generator
Provides a reusable, parameterized 4-phase timing generator for synchronous serial protocols such as I2C and SPI. It produces four single-cycle strobes (`tick_phase[3:0]`) distributed across each configured period, along with two-phase alias outputs (`neg_tick` and `pos_tick`) at the midpoint and end of the period.

The strobes can be used as clock enables for generating serial clocks (such as SCL or SCLK) and coordinating data shifting and sampling without creating a separate clock domain.

Operation
---------
The `serial_phase_tick_gen` module clamps `CLK_DIV` to a minimum of `4` (`DIV`) and counts primary clock cycles from `0` up to `DIV - 1`. It generates:
- `tick_phase[0]`: A one-cycle strobe at the quarter-period point (`1/4`).
- `tick_phase[1]`: A one-cycle strobe at the half-period point (`2/4`, midpoint).
- `tick_phase[2]`: A one-cycle strobe at the three-quarter-period point (`3/4`).
- `tick_phase[3]`: A one-cycle strobe at the end of the period (`4/4`, full period).
- `neg_tick`: Wire alias for `tick_phase[1]` (half-period strobe).
- `pos_tick`: Wire alias for `tick_phase[3]` (end-of-period strobe).

The resulting serial clock frequency is approximately the primary clock frequency divided by `CLK_DIV`.

```text
clk           │ ┌─┐   ┌─┐ ┌─┐   ┌─┐ ┌─┐   ┌─┐ ┌─┐   ┌─┐ ┌─┐
              └─┘ └───┘ └─┘ └───┘ └─┘ └───┘ └─┘ └───┘ └─┘ └─┘
counter       │ 0 │...│P0 │+1 │.│P1 │+1 │.│P2 │+1 │.│P3 │ 0 │
              ───────────────────────────────────────────────
tick_phase[0] │           ┌───┐
              ────────────┘   └──────────────────────────────
tick_phase[1] │                     ┌───┐
(neg_tick)    ──────────────────────┘   └────────────────────
tick_phase[2] │                               ┌───┐
              ────────────────────────────────┘   └──────────
tick_phase[3] │                                         ┌───┐
(pos_tick)    ──────────────────────────────────────────┘   └
              ◄───── 1/4 ─────►
              ◄────────── 1/2 ──────────►
              ◄─────────────── 3/4 ───────────────►
              ◄────────────────── DIV (Full Period) ────────►
```
Where `DIV = (CLK_DIV < 4) ? 4 : CLK_DIV`, with compare thresholds `P0 = (DIV >> 2) - 1`, `P1 = (DIV >> 1) - 1`, `P2 = ((3 * DIV) >> 2) - 1`, and `P3 = DIV - 1`.

How each strobe maps to clock transitions, data updates, and sampling depends on the protocol controller using it (for example, I2C uses all four phases, while SPI only needs `neg_tick` and `pos_tick`).

Frequency Configuration
-----------------------
For a 16 MHz primary clock:

$$
CLK\_DIV = \frac{F_{in}}{F_{bus}} = \frac{16,000,000}{F_{bus}}
$$

Since the result must be an integer number of clock cycles, the actual bus clock frequency may differ slightly from the requested value.

### Example Configurations:
The following configurations are based on a 16 MHz reference clock:

| `CLK_DIV`            | Target Bus Frequency | Example Use Case                  |
|----------------------|----------------------|-----------------------------------|
| ```4```              | 4 MHz                | SPI (4 MHz)                       |
| ```8```              | 2 MHz                | SPI (2 MHz)                       |
| ```16```             | 1 MHz                | I2C Fast Mode+ (Fm+) / SPI (1 MHz)|
| ```32```             | 500 kHz              | SPI (500 kHz)                     |
| ```40```             | 400 kHz              | I2C Fast Mode (Fm)                |
| ```64```             | 250 kHz              | SPI (250 kHz)                     |
| ```160```            | 100 kHz              | I2C Standard Mode (Sm) / SPI      |

A `CLK_DIV` **divisible by 4** (minimum `4`) is recommended for evenly spaced quarter-period strobes and a 50% serial clock duty cycle.

Parameter
---------
- `CLK_DIV` (Default: `16`): Number of primary clock cycles per complete generated period. Values below `4` are clamped to `4`. Use a multiple of `4` for evenly spaced quarter-period strobes.

Ports
-----
| Port             | Direction | Type | Description                                                                   |
|------------------|-----------|------|-------------------------------------------------------------------------------|
| ```clk```        | Input     | wire | Primary system clock.                                                         |
| ```areset```     | Input     | wire | Active-high asynchronous reset.                                               |
| ```tick_phase``` | Output    | reg  | 4-bit bus of one-cycle strobes (`[0]`=1/4, `[1]`=1/2, `[2]`=3/4, `[3]`=full). |
| ```pos_tick```   | Output    | wire | Alias for `tick_phase[3]` (one-cycle strobe at the end of the period).        |
| ```neg_tick```   | Output    | wire | Alias for `tick_phase[1]` (one-cycle strobe at the midpoint of the period).   |

Example Instantiation
---------------------
```verilog
wire [3:0] tick_phase;

// Instantiate 4-phase serial tick generator
serial_phase_tick_gen #(
    .CLK_DIV(160)  // 100 kHz period with a 16 MHz clock
) u_serial_phase_tick_gen (
    .clk       (clk_16mhz),
    .areset    (areset),
    .tick_phase(tick_phase),
    .pos_tick  (),
    .neg_tick  ()
);
```
Use the strobes as clock enables in logic driven by the primary clock. For example, a controller can use `tick_phase[1]` and `tick_phase[3]` to generate the rising and falling edges of an SCL waveform, respectively:
```verilog
always @(posedge clk_16mhz or posedge areset) begin
    if (areset) begin
        scl_reg <= 1'b1;
    end else if (scl_enable) begin
        if (tick_phase[1]) begin
            scl_reg <= 1'b1;  // Rising edge at half-period
        end else if (tick_phase[3]) begin
            scl_reg <= 1'b0;  // Falling edge at end-of-period
        end
    end else begin
        scl_reg <= 1'b1;
    end
end
```
For two-phase controllers such as SPI, connect `neg_tick` and `pos_tick` directly and leave `tick_phase` unconnected if the four-phase output is not needed.

Notes
-----
- The module should be clocked from the primary system clock.
- `tick_phase`, `pos_tick`, and `neg_tick` are clock-enable strobes, not clock signals.
- `CLK_DIV` values below `4` are clamped to `4`; use a multiple of `4` for evenly spaced quarter-period strobes.
- `neg_tick` and `pos_tick` are wire aliases of `tick_phase[1]` and `tick_phase[3]`, requiring no extra flip-flops.
- Resetting the generator between transactions is an integration choice; ensure the parent controller and generator start in a consistent phase.
