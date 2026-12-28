`timescale 1ns/1ps

module pdiv_tb;

reg         clk, rst;
reg  [15:0] a, b;
wire [15:0] result;
wire        valid;

pdiv #(.N(16), .ES(2)) uut (
    .clk(clk), .rst(rst),
    .a(a), .b(b),
    .result(result), .valid(valid)
);

always #5 clk = ~clk;

initial begin
    $dumpfile("pdiv_tb.vcd");
    $dumpvars(0, pdiv_tb);

    clk = 0; rst = 1;
    #10 rst = 0;

    // Test 1: 0 / x = 0
    a = 16'h0000; b = 16'h4000;
    #10;
    $display("0 / pos = %h (expect 0000)", result);

    // Test 2: x / 0 = NaR
    a = 16'h4000; b = 16'h0000;
    #10;
    $display("pos / 0 = %h (expect 8000)", result);

    // Test 3: NaR / x = NaR
    a = 16'h8000; b = 16'h4000;
    #10;
    $display("NaR / x = %h (expect 8000)", result);

    // Test 4: pos / pos = pos
    a = 16'h4000; b = 16'h4000;
    #10;
    $display("pos / pos = %h (expect pos MSB=0)", result);

    // Test 5: neg / pos = neg
    a = 16'hC000; b = 16'h4000;
    #10;
    $display("neg / pos = %h (expect neg MSB=1)", result);

    // Test 6: neg / neg = pos
    a = 16'hC000; b = 16'hC000;
    #10;
    $display("neg / neg = %h (expect pos MSB=0)", result);

    $display("=== PDIV Tests Complete ===");
    #10 $finish;
end

endmodule
