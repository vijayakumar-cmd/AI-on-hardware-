// Fixed-Point Signed Multiplier (Q8.8 format, 16-bit width)
module fixed_point_mul (
    input signed [15:0] a,
    input signed [15:0] b,
    output signed [15:0] out
);
    wire signed [31:0] temp_product;
    assign temp_product = a * b;
    // Arithmetic right shift by 8 bits to scale down the fractional part
    assign out = temp_product[23:8]; 
endmodule

// ReLU Activation Unit
module relu_activation (
    input signed [15:0] in_val,
    output signed [15:0] out_val
);
    assign out_val = (in_val[15] == 1'b1) ? 16'sh0000 : in_val;
endmodule
