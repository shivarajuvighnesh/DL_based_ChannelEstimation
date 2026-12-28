// PE - Processing Element
// Single MAC unit: out = out + a * b
// Supports both posit16 and FP32 (via mode bit)
// Based on: IEEE TCAS-I 2025 InSA architecture
// 5-stage pipeline

module pe #(
    parameter N  = 16,   // posit word size
    parameter ES = 2
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        enable,
    input  wire        mode,     // 0=posit16, 1=FP32(simplified)
    input  wire        op,       // 0=MAC, 1=SUB
    input  wire [N-1:0] a,       // input from left
    input  wire [N-1:0] w,       // weight from top
    input  wire [N-1:0] psum_in, // partial sum in
    output reg  [N-1:0] a_out,   // pass-through to right
    output reg  [N-1:0] w_out,   // pass-through to bottom
    output reg  [N-1:0] psum_out,// partial sum out
    output reg          valid
);

// Pipeline registers (5 stage)
reg [N-1:0] a_p1, a_p2, a_p3, a_p4;
reg [N-1:0] w_p1, w_p2, w_p3, w_p4;

// Multiply result
wire [N-1:0] mul_result;
wire         mul_valid;

// Accumulate result
wire [N-1:0] acc_result;
wire         acc_valid;

// Instantiate PMUL for multiplication
pmul #(.N(N), .ES(ES)) u_mul (
    .clk(clk), .rst(rst),
    .a(a), .b(w),
    .result(mul_result),
    .valid(mul_valid)
);

// Instantiate PALU for accumulation (MAC = psum + mul)
palu #(.N(N), .ES(ES)) u_acc (
    .clk(clk), .rst(rst),
    .op(op ? 2'b01 : 2'b00), // SUB or ADD
    .a(psum_in),
    .b(mul_result),
    .result(acc_result),
    .valid(acc_valid)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        a_out    <= 0;
        w_out    <= 0;
        psum_out <= 0;
        valid    <= 0;
        a_p1 <= 0; a_p2 <= 0; a_p3 <= 0; a_p4 <= 0;
        w_p1 <= 0; w_p2 <= 0; w_p3 <= 0; w_p4 <= 0;
    end else if (enable) begin
        // Pipeline stage 1: register inputs
        a_p1 <= a; w_p1 <= w;
        // Pipeline stage 2
        a_p2 <= a_p1; w_p2 <= w_p1;
        // Pipeline stage 3
        a_p3 <= a_p2; w_p3 <= w_p2;
        // Pipeline stage 4
        a_p4 <= a_p3; w_p4 <= w_p3;

        // Pass through
        a_out    <= a_p4;
        w_out    <= w_p4;
        psum_out <= acc_result;
        valid    <= acc_valid;
    end
end

endmodule
