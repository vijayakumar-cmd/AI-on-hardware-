// Camera Capture Controller for OV7670 (RGB565) to Q8.8 format converter
module camera_capture (
    input pclk,             // Pixel Clock from Camera
    input rst,              // System Reset
    input vsync,            // Frame Sync from Camera
    input href,             // Row Line Sync from Camera
    input [7:0] d_in,       // 8-bit Parallel Camera Data Bus
    output reg signed [15:0] pixel_out, // 16-bit Q8.8 formatted output
    output reg pixel_valid  // Trigger for CNN accelerator load
);

    reg byte_idx;           // Tracks first/second byte of RGB565 pixel
    reg [15:0] rgb565_reg;  // Temp holding register for raw pixel

    always @(posedge pclk or posedge rst) begin
        if (rst) begin
            byte_idx <= 1'b0;
            rgb565_reg <= 16'h0000;
            pixel_out <= 16'h0000;
            pixel_valid <= 1'b0;
        end else if (vsync) begin
            byte_idx <= 1'b0;
            pixel_valid <= 1'b0;
        end else if (href) begin
            if (byte_idx == 1'b0) begin
                // Store first byte (R[4:0] and upper bits of G[5:3])
                rgb565_reg[15:8] <= d_in;
                byte_idx <= 1'b1;
                pixel_valid <= 1'b0;
            end else begin
                // Store second byte (lower bits of G[2:0] and B[4:0])
                rgb565_reg[7:0] <= d_in;
                byte_idx <= 1'b0;
                
                // Process captured pixel. 
                // For simplicity, let's convert the Green channel to fixed-point Q8.8
                // Green has 6 bits in RGB565 (bits [10:5])
                // Scale 6-bit channel (0-63) up to Q8.8 format
                pixel_out <= {2'b00, rgb565_reg[10:5], 8'h00} / 64;
                pixel_valid <= 1'b1;
            end
        end else begin
            pixel_valid <= 1'b0;
        end
    end
endmodule
