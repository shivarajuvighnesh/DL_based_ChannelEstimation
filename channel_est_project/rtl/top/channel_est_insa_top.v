module channel_est_insa_top #(
    parameter N = 8   // change this to 8 or 16 for each test
)(
    input  wire        clk125,
    input  wire [1:0]  btn,
    output wire [3:0]  led
);

reg [26:0] clk_div;
always @(posedge clk125) clk_div <= clk_div + 1;
wire slow_clk = clk_div[26];

wire rst = btn[1];

// Detect rising edge of btn[0] to pulse "start" once per press
reg btn0_prev;
always @(posedge slow_clk or posedge rst) begin
    if (rst) btn0_prev <= 0;
    else btn0_prev <= btn[0];
end
wire start_pulse = btn[0] & ~btn0_prev;

// Fixed test data: all elements = +1.0 in posit16 (0x4000)
wire [N*N*16-1:0] weight_in = {(N*N){16'h4000}};
wire [N*N*16-1:0] data_in   = {(N*N){16'h4000}};
wire [N*N*16-1:0] result_out;
wire done;

insa #(.N(N), .DW(16)) u_insa (
    .clk(slow_clk),
    .rst(rst),
    .start(start_pulse),
    .op_mode(2'b00),
    .weight_in(weight_in),
    .data_in(data_in),
    .result_out(result_out),
    .done(done)
);

// LED0 = done flag, LED1 = result[0] sign bit, others tied low
assign led[0] = done;
assign led[1] = result_out[15];
assign led[3:2] = 2'b00;

endmodule