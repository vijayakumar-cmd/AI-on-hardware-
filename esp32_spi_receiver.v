// SPI Slave Receiver for ESP32-CAM to Q8.8 format converter
module esp32_spi_receiver (
    input sck,              // SPI Clock from ESP32
    input rst,              // FPGA Master Reset
    input cs,               // Active-low Chip Select from ESP32
    input mosi,             // SPI Data Line from ESP32
    output reg signed [15:0] pixel_out, // 16-bit Q8.8 formatted output
    output reg pixel_valid  // Pulse indicating a completed pixel is ready
);

    reg [3:0] bit_cnt;      // Counter for 16 incoming bits
    reg [15:0] shift_reg;   // Internal buffer holding incoming bits

    always @(posedge sck or posedge rst) begin
        if (rst) begin
            bit_cnt <= 4'd0;
            shift_reg <= 16'h0000;
            pixel_out <= 16'h0000;
            pixel_valid <= 1'b0;
        end else if (cs) begin
            // If Chip Select is high (idle), reset transfer registers
            bit_cnt <= 4'd0;
            pixel_valid <= 1'b0;
        end else begin
            // Shift in bits on rising edges of SCK
            shift_reg <= {shift_reg[14:0], mosi};
            
            if (bit_cnt == 4'd15) begin
                bit_cnt <= 4'd0;
                pixel_out <= {shift_reg[14:0], mosi}; // Complete 16-bit Q8.8 pixel
                pixel_valid <= 1'b1;                  // Alert CNN Accelerator
            end else begin
                bit_cnt <= bit_cnt + 1'b1;
                pixel_valid <= 1'b0;
            end
        end
    end
endmodule
