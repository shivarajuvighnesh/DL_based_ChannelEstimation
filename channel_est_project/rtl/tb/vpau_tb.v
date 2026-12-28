`timescale 1ns/1ps

module vpau_tb;

reg         clk, rst;
reg  [2:0]  op;
reg  [63:0] va, vb;
wire [63:0] vresult;
wire [15:0] vredsum;
wire        valid;

vpau #(.N(16), .ES(2), .LANES(4)) uut (
    .clk(clk), .rst(rst),
    .op(op), .va(va), .vb(vb),
    .vresult(vresult),
    .vredsum(vredsum),
    .valid(valid)
);

always #5 clk = ~clk;

initial begin
    $dumpfile("vpau_tb.vcd");
    $dumpvars(0, vpau_tb);

    clk = 0; rst = 1;
    #10 rst = 0;

    // Test 1: VADD - vector add with zeros
    op = 3'b000;
    va = {16'h4000, 16'h4000, 16'h4000, 16'h4000};
    vb = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    #20;
    $display("VADD pos+0 = %h (expect 4000400040004000)", vresult);

    // Test 2: VSUB - vector sub
    op = 3'b001;
    va = {16'h4000, 16'h4000, 16'h4000, 16'h4000};
    vb = {16'h4000, 16'h4000, 16'h4000, 16'h4000};
    #20;
    $display("VSUB a-a = %h (expect 0000000000000000)", vresult);

    // Test 3: VMUL - vector multiply by zero
    op = 3'b010;
    va = {16'h4000, 16'h4800, 16'h5000, 16'h5800};
    vb = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    #20;
    $display("VMUL a*0 = %h (expect 0000000000000000)", vresult);

    // Test 4: VDIV - div by zero = NaR
    op = 3'b011;
    va = {16'h4000, 16'h4000, 16'h4000, 16'h4000};
    vb = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    #20;
    $display("VDIV a/0 = %h (expect 8000800080008000)", vresult);

    $display("=== VPAU Tests Complete ===");
    #10 $finish;
end

endmodule
