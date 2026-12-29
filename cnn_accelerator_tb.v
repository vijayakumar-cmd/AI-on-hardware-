`timescale 1ns / 1ps

module cnn_accelerator_tb;

    reg clk;
    reg rst;
    reg start;
    reg [15:0] pixel_in;
    reg pixel_valid;
    
    wire [15:0] feature_out;
    wire out_valid;
    wire ready;

    // Instantiate the Unit Under Test (UUT)
    cnn_accelerator uut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .pixel_in(pixel_in),
        .pixel_valid(pixel_valid),
        .feature_out(feature_out),
        .out_valid(out_valid),
        .ready(ready)
    );

    // Clock Generation (100MHz)
    always #5 clk = ~clk;

    initial begin
        // Initialize Signals
        clk = 0;
        rst = 1;
        start = 0;
        pixel_in = 0;
        pixel_valid = 0;

        #100;
        rst = 0; // Release reset
        #20;
        
        // Start processing a mock 1x32 row of data
        start = 1;
        #10;
        start = 0;
        
        // Stream 32 dummy pixel values
        pixel_valid = 1;
        pixel_in = 16'h0100; // Value of 1.00 in Q8.8
        #320;
        
        pixel_valid = 0;
        pixel_in = 0;
        
        // Wait for Calculation and Output Done
        @(posedge out_valid);
        $display("Simulation Check: Feature Output = 16'h%h", feature_out);
        
        #100;
        $finish;
    end

endmodule
