`timescale 1ns/1ps

module insa_tb;

reg         clk, rst, start, op;
reg  [63:0] row_in, col_in;
wire [63:0] psum_out;
wire        valid;

insa #(.N(16), .ES(2), .SIZE(4)) uut (
    .clk(clk), .rst(rst),
    .start(start), .op(op),
    .row_in(row_in), .col_in(col_in),
    .psum_out(psum_out),
    .valid(valid)
);

always #5 clk = ~clk;

initial begin
    $dumpfile("insa_tb.vcd");
    $dumpvars(0, insa_tb);

    clk = 0; rst = 1; start = 0; op = 0;
    #20 rst = 0;

    // Test: row = [1,1,1,1] x col = [0,0,0,0] = [0,0,0,0]
    row_in = {16'h4000, 16'h4000, 16'h4000, 16'h4000};
    col_in = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    start = 1;
    #100;
    $display("Row x Zero col = %h (expect all 0)", psum_out);

    // Test: row = [pos,0,0,0] x col = [pos,0,0,0]
    row_in = {16'h4000, 16'h0000, 16'h0000, 16'h0000};
    col_in = {16'h4000, 16'h0000, 16'h0000, 16'h0000};
    #100;
    $display("Single pos x pos = %h", psum_out);

    // Test: all zeros
    row_in = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    col_in = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    #100;
    $display("Zero x Zero = %h (expect all 0)", psum_out);

    $display("=== InSA Tests Complete ===");
    $display("Valid = %b", valid);
    #10 $finish;
end

endmodule
