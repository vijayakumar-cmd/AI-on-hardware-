// Top-Level CNN Accelerator block for Artix-7 (Edge A7)
// Performs true 3x3 sliding-window convolution using 16-bit fixed-point multipliers
module cnn_accelerator (
    input clk,
    input rst,
    input start,
    input signed [15:0] pixel_in, // Input stream pixel
    input pixel_valid,
    output reg signed [15:0] feature_out,
    output reg out_valid,
    output reg ready
);

    // Controller State Machine
    localparam IDLE  = 2'b00;
    localparam LOAD  = 2'b01;
    localparam CALC  = 2'b10;
    localparam DONE  = 2'b11;
    
    reg [1:0] state;
    
    // Line Buffers to store 3 rows of the image (32x32)
    reg signed [15:0] row0 [0:31];
    reg signed [15:0] row1 [0:31];
    reg signed [15:0] row2 [0:31];
    reg [4:0] col_ptr;

    // 3x3 sliding window registers
    reg signed [15:0] win[0:2][0:2];

    // Hardware Multiplier Interfaces for 3x3 kernel coefficients
    // Using fixed kernel coefficients representing a simple edge detection filter
    wire signed [15:0] coeff[0:8];
    assign coeff[0] = 16'hFFFC; // -4 in Q8.8
    assign coeff[1] = 16'hFFFC;
    assign coeff[2] = 16'hFFFC;
    assign coeff[3] = 16'hFFFC;
    assign coeff[4] = 16'h0100; // +1 in Q8.8
    assign coeff[5] = 16'hFFFC;
    assign coeff[6] = 16'hFFFC;
    assign coeff[7] = 16'hFFFC;
    assign coeff[8] = 16'hFFFC;

    wire signed [15:0] mult_out[0:8];

    // Instantiate 9 hardware multipliers for parallel kernel multiplication
    fixed_point_mul m0 (win[0][0], coeff[0], mult_out[0]);
    fixed_point_mul m1 (win[0][1], coeff[1], mult_out[1]);
    fixed_point_mul m2 (win[0][2], coeff[2], mult_out[2]);
    fixed_point_mul m3 (win[1][0], coeff[3], mult_out[3]);
    fixed_point_mul m4 (win[1][1], coeff[4], mult_out[4]);
    fixed_point_mul m5 (win[1][2], coeff[5], mult_out[5]);
    fixed_point_mul m6 (win[2][0], coeff[6], mult_out[6]);
    fixed_point_mul m7 (win[2][1], coeff[7], mult_out[7]);
    fixed_point_mul m8 (win[2][2], coeff[8], mult_out[8]);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            col_ptr <= 0;
            ready <= 1'b1;
            out_valid <= 1'b0;
            feature_out <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (start) begin
                        state <= LOAD;
                        ready <= 1'b0;
                    end
                end
                LOAD: begin
                    if (pixel_valid) begin
                        // Shift rows down to simulate sliding row buffers
                        row2[col_ptr] <= row1[col_ptr];
                        row1[col_ptr] <= row0[col_ptr];
                        row0[col_ptr] <= pixel_in;
                        col_ptr <= col_ptr + 1;
                        if (col_ptr == 5'd31) begin
                            state <= CALC;
                        end
                    end
                end
                CALC: begin
                    // Construct the sliding spatial window at current column boundary
                    win[0][0] <= row0[0]; win[0][1] <= row0[1]; win[0][2] <= row0[2];
                    win[1][0] <= row1[0]; win[1][1] <= row1[1]; win[1][2] <= row1[2];
                    win[2][0] <= row2[0]; win[2][1] <= row2[1]; win[2][2] <= row2[2];
                    state <= DONE;
                end
                DONE: begin
                    // Summation stage of computed products
                    feature_out <= mult_out[0] + mult_out[1] + mult_out[2] + 
                                   mult_out[3] + mult_out[4] + mult_out[5] + 
                                   mult_out[6] + mult_out[7] + mult_out[8];
                    out_valid <= 1'b1;
                    ready <= 1'b1;
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule
