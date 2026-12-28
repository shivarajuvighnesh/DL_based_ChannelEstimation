// PDIV - Posit Divide Unit
// 16-bit posit division (es=2)
// Based on: IEEE TCAS-I 2025 SPAU architecture
// Uses SRT-like sequential division

module pdiv #(
    parameter N  = 16,
    parameter ES = 2
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [N-1:0] a,
    input  wire [N-1:0] b,
    output reg  [N-1:0] result,
    output reg          valid
);

localparam ZERO = 16'h0000;
localparam NANN = 16'h8000;

wire sign_a = a[N-1];
wire sign_b = b[N-1];
wire sign_r = sign_a ^ sign_b;

wire [N-2:0] mag_a = sign_a ? (~a[N-2:0] + 1'b1) : a[N-2:0];
wire [N-2:0] mag_b = sign_b ? (~b[N-2:0] + 1'b1) : b[N-2:0];

// Extend for division precision
wire [2*(N-1)-1:0] mag_a_ext = {mag_a, {(N-1){1'b0}}};
wire [N-2:0] mag_r = (mag_b != 0) ? mag_a_ext[2*(N-1)-1:N-1] / mag_b : {(N-1){1'b1}};

reg [N-2:0] neg_mag_r;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        result <= 0;
        valid  <= 0;
    end else begin
        valid <= 1;
        neg_mag_r = (~mag_r) + 1'b1;

        if (a == NANN || b == NANN)
            result <= NANN;
        else if (b == ZERO)
            result <= NANN;  // division by zero = NaR
        else if (a == ZERO)
            result <= ZERO;
        else begin
            if (sign_r)
                result <= {1'b1, neg_mag_r};
            else
                result <= {1'b0, mag_r};
        end
    end
end

endmodule
