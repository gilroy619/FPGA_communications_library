# Memory (RAM)
Provides a reusable, parameterized synchronous RAM block designed for FPGA communication and buffering subsystems.

Memory Layout 
-------------
The memory block organizes data linearly based on the configured address and data widths. By default, it creates a 16-entry array where each index holds a single byte (8 bits):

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
- **Synchronous Action**: All reads and writes occur on the rising edge (`posedge`) of the system clock.
- **Read-First Behavior**: Because the write operation uses a non-blocking assignment (`<=`), if a read and write target the same address during the same clock edge, the previously stored value is returned on `r_data`. The newly written value becomes available on subsequent read operations.
- **Data Persistence**: Outputs latch on `r_data` and remain stable until a new read operation is explicitly enabled via `r_en`.  

Parameters
----------
- ```INIT_FILE``` (Default: ```mem_init.txt```): Provide the name and location of the file to initialize the memory with at the start.
- ```DATA_WIDTH``` (Default: ```8```): Bit-width of each individual memory allocation row.
- ```ADDR_WIDTH``` (Default: ```4```): Total bit-width of addressing lines (Total depth = 2^{ADDR_WIDTH}).


Example Instantiation
---------------------
```verilog
memory #(
    .INIT_FILE("mem_init.txt"),
    .DATA_WIDTH(8),
    .ADDR_WIDTH(4)
) mem_inst (
    .clk(clk),        // 16 MHz system clock
    .w_en(w_en),      // Write enable (Active High)
    .r_en(r_en),      // Read enable (Active High)
    .w_addr(w_addr),  // Write destination address bus [3:0]
    .r_addr(r_addr),  // Read source address bus [3:0]
    .w_data(w_data),  // Input data payload bus [7:0]
    .r_data(r_data)   // Output registered data bus [7:0]
);
```


Notes
-----
- This module is intended to be driven from the primary system clock.
- Read and write operations are synchronous.
- If no `INIT_FILE` is defined or found during testbench simulation steps, unwritten memory lines will read back as uninitialized states (`X` or garbage data).