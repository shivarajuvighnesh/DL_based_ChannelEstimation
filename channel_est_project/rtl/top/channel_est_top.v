module channel_est_top (
    input  wire        clk125,
    input  wire [1:0]  sw,
    input  wire [1:0]  btn,
    output wire [3:0]  led
);

reg [26:0] clk_div;
always @(posedge clk125) clk_div <= clk_div + 1;
wire slow_clk = clk_div[26];

wire rst = btn[0] & btn[1];

wire [15:0] a_test = sw[0] ? 16'h4000 : 16'h0000;
wire [15:0] b_test = sw[1] ? 16'h4000 : 16'h0000;

wire [15:0] spau_result;
wire        spau_valid;

spau #(.N(16), .ES(2)) u_spau (
    .clk(slow_clk),
    .rst(rst),
    .op(3'b000),
    .a(a_test),
    .b(b_test),
    .result(spau_result),
    .valid(spau_valid)
);

assign led = spau_valid ? spau_result[15:12] : 4'b0000;

endmodule