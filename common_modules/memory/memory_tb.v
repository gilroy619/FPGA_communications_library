`timescale 1ns / 1ps //unit time / precision
module memory_tb ();
  // Inputs
  reg clk;
  reg w_en;
  reg r_en;
  reg [3:0] w_addr;
  reg [3:0] r_addr;
  reg [7:0] w_data;

  // Outputs
  wire [7:0] r_data;

  // Variable for memory address location loop
  integer mem_addr_count;

  // Simulation duration (ns)
  localparam integer DURATION = 10000;

  // Device Under Test (DUT) instantiation
  memory #(
      .INIT_FILE("mem_init.txt")
  ) DUT (
      .clk(clk),
      .w_en(w_en),
      .r_en(r_en),
      .w_addr(w_addr),
      .r_addr(r_addr),
      .w_data(w_data),
      .r_data(r_data)
  );

  // Clock Generation: 16 MHz Target Frequency
  // Period = 1 / 16MHz = 62.5ns
  // Toggle half-period = 62.5ns / 2 = 32.5ns
  always begin
    #31.25
        clk = ~clk;
  end

  // Initialize DUT inputs and conduct tests
  initial begin
    clk = 1'b0;
    w_en   = 0;
    r_en   = 0;
    w_addr = 0;
    r_addr = 0;
    w_data = 0;

    // Test - 1: Sequentially read all slots to verify INIT_FILE array injection (Will be garbage if init file is not used)
    for (mem_addr_count = 0; mem_addr_count < 16; mem_addr_count = mem_addr_count + 1) begin
      #(2 * 31.25) // Delay 62.5ns (Exactly 1 Clock Cycle)
      r_addr = mem_addr_count;
      r_en = 1;

      #(2 * 31.25) // Hold for 1 Clock Cycle to latch output register
      r_addr = 0;
      r_en = 0;
    end

    // Test - 2: Write payload to address 0x0f and read back
    #(2 * 31.25)
    w_addr = 'h0f;
    w_data = 'hA5;
    w_en   = 1;

    #(2 * 31.25) // Deassert write pins after 1 clock cycle
    w_addr = 0;
    w_data = 0;
    w_en   = 0;

    #(2 * 31.25) // Request to read from target address
    r_addr = 'h0f;
    r_en = 1;

    #(2 * 31.25)
    r_addr = 0;
    r_en = 0;
  end

  // Run simulation and generate VCD waveform file
  initial begin
    // Create simulation value change dump output file
    $dumpfile("memory_tb.vcd");
    // 0 = Watch all variables here and in all inherited modules (all layers). 1 = 1 layer deep. 2 = 2 layers deep
    $dumpvars(0, memory_tb);

    #(DURATION)  // Wait for duration
    $display(
        "Finished"
    );
    $finish;
  end

endmodule
