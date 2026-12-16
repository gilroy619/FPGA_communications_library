# SPI Tick Generator
Provides a reusable, parameterized timing generator for SPI clock generation. It produces single-cycle `neg_tick` and `pos_tick` strobes at the midpoint and end of each configured interval.

The strobes can be used as clock enables for generating SCLK and coordinating data shifting and sampling without creating a separate clock domain.

Operation
---------
The `spi_tick_gen` module counts primary clock cycles up to TICK_COUNT - 1. It generates:
- `neg_tick`: A one-cycle strobe at the midpoint of the interval.
- `pos_tick`: A one-cycle strobe at the end of the interval.

When used to toggle SCLK at both strobes, the resulting SPI clock frequency is approximately the primary clock frequency divided by `TICK_COUNT`.

```text
clk       │ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐  
          └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘ └─┘
counter   │ 0 │ 1 │...│H-1│ H │...│N-2│N-1│ 0 │ 1 │.
          ──────────────────────────────────────────
neg_tick  │           ┌───┐ 
          ────────────┘   └─────────────────────────
pos_tick  │                            ┌───┐ 
          ─────────────────────────────┘   └────────
          ◄─────── H ────────►
          ◄──────────────── N ───────────────►
```
Where `N = TICK_COUNT` and `H = TICK_COUNT >> 1`.

The actual SCLK edge associated with each strobe depends on how the SPI master uses it and on the configured SPI mode.

Baud Rate Configuration
-----------------------
For a 16 MHz primary clock:

$$
TICK\_COUNT = \frac{F_{in}}{F_{sclk}} = \frac{16,000,000}{F_{sclk}}
$$

Since the result must be an integer number of clock cycles, the actual SPI clock frequency may differ slightly from the requested value.

### Common Configurations:
The following configurations are based on a 16 MHz reference clock:

| `TICK_COUNT`           | Target SPI Clock (Baud Rate) |
|------------------------|------------------------------|
| ```2```                | 8 MHz                        |
| ```4```                | 4 MHz                        |
| ```8```                | 2 MHz                        |
| ```16``` *(Default)*   | 1 MHz                        |
| ```32```               | 500 kHz                      |
| ```64```               | 250 kHz                      |
| ```160```              | 100 kHz                      |

These values assume SCLK toggles at both strobes. An **even** `TICK_COUNT` is recommended for evenly spaced strobes and a 50% SCLK duty cycle.

Parameter
---------
- `TICK_COUNT` (Default: `16`): Number of primary clock cycles per complete SCLK period when toggling at both strobes. Use an even value of at least 2.
Ports
-----
| Port           | Direction | Type | Description                                       |
|----------------|-----------|------|---------------------------------------------------|
| ```clk```      | Input     | wire | Primary system clock.                             |
| ```areset```   | Input     | wire | Active-high asynchronous reset.                   |
| ```pos_tick``` | Output    | reg  | One-cycle strobe at the end of the interval.      |
| ```neg_tick``` | Output    | reg  | One-cycle strobe at the midpoint of the interval. |

Example Instantiation
---------------------
```verilog
wire pos_tick;
wire neg_tick;

// Instantiate SPI tick generator
spi_tick_gen #(
    .TICK_COUNT(16) // 1 MHz SCLK with a 16 MHz clock
) u_spi_tick_gen (
    .clk(clk_16mhz),
    .areset(areset),
    .pos_tick(pos_tick),
    .neg_tick(neg_tick)
);
```
Use the strobes as clock enables in logic driven by the primary clock:
```verilog
always @(posedge clk_16mhz or posedge areset) begin
    if (areset) begin
        sclk_reg <= 1'b0;
    end else if (master_busy) begin
        if (neg_tick || pos_tick)
            sclk_reg <= ~sclk_reg;
    end else begin
        sclk_reg <= 1'b0;
    end
end
```
This SCLK example illustrates toggling at both strobes for SPI mode 0 only. Other modes require the appropriate idle polarity and data-shifting and sampling behavior.

Notes
-----
- The module should be clocked from the primary system clock.
- `pos_tick` and `neg_tick` are clock-enable strobes, not clock signals.
- The example's SCLK frequency assumes one SCLK transition at each strobe.
- Resetting the generator between transactions is an integration choice; ensure the master and generator start in a consistent state.
