`timescale 1ns/1ps

module spau_tb;

reg        clk, rst;
reg  [2:0] op;
reg  [15:0] a, b;
wire [15:0] result;
wire        valid;

spau #(.N(16), .ES(2)) uut (
    .clk(clk), .rst(rst),
    .op(op), .a(a), .b(b),
    .result(result), .valid(valid)
);

always #5 clk = ~clk;

initial begin
    $dumpfile("spau_tb.vcd");
    $dumpvars(0, spau_tb);

    clk = 0; rst = 1;
    #10 rst = 0;

    // ADD
    op = 3'b000; a = 16'h4000; b = 16'h0000;
    #20;
    $display("PADD: %h + 0 = %h (expect 4000)", a, result);

    // SUB
    op = 3'b001; a = 16'h4000; b = 16'h4000;
    #20;
    $display("PSUB: a-a = %h (expect 0000)", result);

    // CMP
    op = 3'b010; a = 16'h4800; b = 16'h4000;
    #20;
    $display("PSLT: a>b = %h (expect 0001)", result);

    // MUL
    op = 3'b011; a = 16'h4000; b = 16'h0000;
    #20;
    $display("PMUL: a*0 = %h (expect 0000)", result);

    // DIV
    op = 3'b100; a = 16'h0000; b = 16'h4000;
    #20;
    $display("PDIV: 0/b = %h (expect 0000)", result);

    // DIV by zero
    op = 3'b100; a = 16'h4000; b = 16'h0000;
    #20;
    $display("PDIV: a/0 = %h (expect 8000 NaR)", result);

    $display("=== SPAU Tests Complete ===");
    #10 $finish;
end

endmodule
