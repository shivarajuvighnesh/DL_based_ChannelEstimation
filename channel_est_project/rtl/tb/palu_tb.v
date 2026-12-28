// Testbench for PALU - Posit Arithmetic Logic Unit
`timescale 1ns/1ps

module palu_tb;

reg         clk, rst;
reg  [1:0]  op;
reg  [15:0] a, b;
wire [15:0] result;
wire        valid;

// Instantiate PALU
palu #(.N(16), .ES(2)) uut (
    .clk(clk), .rst(rst),
    .op(op), .a(a), .b(b),
    .result(result), .valid(valid)
);

// Clock
always #5 clk = ~clk;

initial begin
    $dumpfile("palu_tb.vcd");
    $dumpvars(0, palu_tb);

    clk = 0; rst = 1;
    #10 rst = 0;

    // Test 1: ADD - zero + zero = zero
    op = 2'b00; a = 16'h0000; b = 16'h0000;
    #10;
    $display("ADD 0+0 = %h (expect 0000)", result);

    // Test 2: ADD - positive + positive
    op = 2'b00; a = 16'h4000; b = 16'h4000;
    #10;
    $display("ADD pos+pos = %h", result);

    // Test 3: SUB - a - a = 0
    op = 2'b01; a = 16'h4000; b = 16'h4000;
    #10;
    $display("SUB a-a = %h (expect 0000)", result);

    // Test 4: SUB - positive - zero = positive
    op = 2'b01; a = 16'h4000; b = 16'h0000;
    #10;
    $display("SUB pos-0 = %h (expect 4000)", result);

    // Test 5: CMP - a > b
    op = 2'b10; a = 16'h4800; b = 16'h4000;
    #10;
    $display("CMP a>b = %h (expect 0001)", result);

    // Test 6: CMP - a < b
    op = 2'b10; a = 16'h4000; b = 16'h4800;
    #10;
    $display("CMP a<b = %h (expect 0000)", result);

    // Test 7: NaR input
    op = 2'b00; a = 16'h8000; b = 16'h4000;
    #10;
    $display("ADD NaR+x = %h (expect 8000)", result);

    // Test 8: ADD - negative + positive
    op = 2'b00; a = 16'hC000; b = 16'h4000;
    #10;
    $display("ADD neg+pos = %h (expect 0000)", result);

    $display("=== PALU Tests Complete ===");
    #10 $finish;
end

endmodule
