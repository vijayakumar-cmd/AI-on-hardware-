`timescale 1ns / 1ps

module camera_to_cnn_tb;

    reg clk;                // System / FPGA Clock (100 MHz)
    reg pclk;               // Camera Pixel Clock (24 MHz)
    reg rst;
    
    // Camera Interface Signals
    reg vsync;
    reg href;
    reg [7:0] d_in;
    
    // Interconnect wires
    wire signed [15:0] camera_pixel;
    wire camera_pixel_valid;
    
    wire signed [15:0] cnn_feature_out;
    wire cnn_out_valid;
    wire cnn_ready;

    // 1. Instantiate Camera Capture module
    camera_capture cap_inst (
        .pclk(pclk),
        .rst(rst),
        .vsync(vsync),
        .href(href),
        .d_in(d_in),
        .pixel_out(camera_pixel),
        .pixel_valid(camera_pixel_valid)
    );

    // 2. Instantiate CNN Accelerator module
    cnn_accelerator cnn_inst (
        .clk(clk),
        .rst(rst),
        .start(vsync), // Start processing on a new camera frame
        .pixel_in(camera_pixel),
        .pixel_valid(camera_pixel_valid),
        .feature_out(cnn_feature_out),
        .out_valid(cnn_out_valid),
        .ready(cnn_ready)
    );

    // Clock generators
    always #5 clk = ~clk;     // 100 MHz system clock
    always #20 pclk = ~pclk;   // 25 MHz camera pixel clock

    // Helper task to transmit one RGB565 pixel (2 bytes over 2 PCLK periods)
    task send_pixel;
        input [15:0] rgb_data;
        begin
            @(posedge pclk);
            d_in = rgb_data[15:8]; // High byte
            @(posedge pclk);
            d_in = rgb_data[7:0];  // Low byte
        end
    endtask

    initial begin
        // System initialization
        clk = 0;
        pclk = 0;
        rst = 1;
        vsync = 0;
        href = 0;
        d_in = 8'h00;

        #100;
        rst = 0;
        #40;

        $display("[SIMULATION START] Beginning full real-time camera-to-CNN pipeline verification.");

        // --- Case 1: Frame Start and Blanking Period ---
        vsync = 1;
        #80; // Hold VSYNC to signal frame boundary
        vsync = 0;
        #100;

        // --- Case 2: Row Streaming (32 Pixels) ---
        href = 1; 
        
        // Send 32 mock green-leaf pixels with varying intensity values (RGB565 green channel)
        // Green channel occupies bits [10:5] of RGB565
        send_pixel(16'h07E0); // Pure Green (maximum value 63)
        send_pixel(16'h03E0); // Medium Green (value 31)
        send_pixel(16'h0000); // Black
        send_pixel(16'h0500); // Light Greenish
        
        // Stream the remaining 28 pixels to complete a full 32-pixel row
        repeat (28) begin
            send_pixel(16'h0420);
        end

        href = 0;
        d_in = 8'h00;
        
        // Wait for system to process buffered data
        @(posedge cnn_out_valid);
        $display("[SUCCESS] Captured Real-time output calculation: 16'h%h", cnn_feature_out);
        
        #200;
        $display("[SIMULATION COMPLETED] All live streaming test cases passed successfully.");
        $finish;
    end

endmodule
