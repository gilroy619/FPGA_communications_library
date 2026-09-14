# Synchronous FIFO
Provides a reusable, parameterized First-In, First-Out (FIFO) queue for temporarily buffering data between synchronous logic blocks.

Memory Layout 
-------------
The FIFO stores data in a memory array addressed by the write and read pointers. The default configuration provides 16 entries, with each entry holding 8 bits:

```text
       Addresses             Data Width (8 bits)
    +--------------+-------------------------------------+

    |  Hex  |  Dec |  [7]   [6]   [5]   ...   [1]   [0]  |
    +-------+------+-------------------------------------+

    |  0x0  |   0  | Bit7 | Bit6 | Bit5 | ... | Bit1 | Bit0 |
    |  0x1  |   1  | Bit7 | Bit6 | Bit5 | ... | Bit1 | Bit0 |
    |  0x2  |   2  | Bit7 | Bit6 | Bit5 | ... | Bit1 | Bit0 |
    |  ...  |  ... |                 ...                 |
    |  0x0F |  15  | Bit7 | Bit6 | Bit5 | ... | Bit1 | Bit0 |
    +-------+------+-------------------------------------+
```

Operation
---------
- **Write**: When ```w_en``` is high and the FIFO is not full, ```d_in``` is written to the current write position and the write pointer advances.
- **Read**: When ```r_en``` is high and the FIFO is not empty, the next queued value is transferred to ```d_out``` and the read pointer advances.
- **FIFO Ordering**: Data is read in the same order it was written.
- **Full/Empty Status**: ```queue_full``` prevents writes when the FIFO has no available entries, while ```queue_empty``` prevents reads when no data is available.

The write and read pointers contain an additional bit beyond the memory address width. This allows the FIFO to distinguish between the full and empty states when the pointers contain the same memory address.

Parameters
----------
- ```DATA_WIDTH``` (Default: ```8```): Bit-width of each FIFO entry.
- ```ADDR_WIDTH``` (Default: ```4```): Address width of the FIFO memory (Total depth = 2^{ADDR_WIDTH}).


Example Instantiation
---------------------
```verilog
memory #(
    .INIT_FILE("mem_init.txt"),
    .DATA_WIDTH(8),
    .ADDR_WIDTH(4)
) mem_inst (
    .clk(clk),                // System clock
    .reset(reset),            // Active-high synchronous reset
    .w_en(w_en),              // Write enable (Active High)
    .r_en(r_en),              // Read enable (Active High)
    .d_in(d_in),              // Input data [7:0]
    .d_out(d_out),            // Output data [7:0]
    .queue_full(queue_full),  // FIFO full flag
    .queue_empty(queue_empty) // FIFO empty flag
);
```


Notes
-----
- This module is intended to be driven from a single synchronous system clock.
- Read and write operations are synchronous.
- Writes are ignored while ```queue_full``` is high.
- Reads are ignored while ```queue_empty``` is high.
- FIFO depth is 2^{ADDR_WIDTH} entries.