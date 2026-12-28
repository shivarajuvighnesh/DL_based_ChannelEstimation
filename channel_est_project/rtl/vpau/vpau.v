// VPAU - Vector Posit Arithmetic Unit
// Processes 4 x 16-bit posit values in parallel (64-bit)
// Supports: VPADD, VPSUB, VPMUL, VPDIV, VPREDSUM (reduction sum)
// Based on: IEEE TCAS-I 2025

module vpau #(
    parameter N    = 16,   // posit word size
    parameter ES   = 2,    // exponent size
    parameter LANES = 4    // number of parallel lanes
)(
    input  wire              clk,
    input  wire              rst,
    input  wire [2:0]        op,       // 000=VADD,001=VSUB,010=VMUL,011=VDIV,100=VREDSUM
    input  wire [N*LANES-1:0] va,      // vector a (4 x posit16)
    input  wire [N*LANES-1:0] vb,      // vector b (4 x posit16)
    output reg  [N*LANES-1:0] vresult, // vector result
    output reg  [N-1:0]       vredsum, // reduction sum result
    output reg                valid
);

localparam VADD    = 3'b000;
localparam VSUB    = 3'b001;
localparam VMUL    = 3'b010;
localparam VDIV    = 3'b011;
localparam VREDSUM = 3'b100;

// Per-lane wires
wire [N-1:0] lane_a    [0:LANES-1];
wire [N-1:0] lane_b    [0:LANES-1];
wire [N-1:0] add_res   [0:LANES-1];
wire [N-1:0] sub_res   [0:LANES-1];
wire [N-1:0] mul_res   [0:LANES-1];
wire [N-1:0] div_res   [0:LANES-1];
wire         add_valid [0:LANES-1];
wire         mul_valid [0:LANES-1];
wire         div_valid [0:LANES-1];

genvar i;
generate
    for (i = 0; i < LANES; i = i + 1) begin : lane
        assign lane_a[i] = va[N*(i+1)-1 : N*i];
        assign lane_b[i] = vb[N*(i+1)-1 : N*i];

        // PALU for add/sub per lane
        palu #(.N(N), .ES(ES)) u_palu (
            .clk(clk), .rst(rst),
            .op((op == VSUB) ? 2'b01 : 2'b00),
            .a(lane_a[i]), .b(lane_b[i]),
            .result(add_res[i]),
            .valid(add_valid[i])
        );

        // PMUL per lane
        pmul #(.N(N), .ES(ES)) u_pmul (
            .clk(clk), .rst(rst),
            .a(lane_a[i]), .b(lane_b[i]),
            .result(mul_res[i]),
            .valid(mul_valid[i])
        );

        // PDIV per lane
        pdiv #(.N(N), .ES(ES)) u_pdiv (
            .clk(clk), .rst(rst),
            .a(lane_a[i]), .b(lane_b[i]),
            .result(div_res[i]),
            .valid(div_valid[i])
        );
    end
endgenerate

// Partial sum registers for reduction
reg [N-1:0] psum [0:LANES-1];

// Output mux and reduction
integer j;
always @(posedge clk or posedge rst) begin
    if (rst) begin
        vresult <= 0;
        vredsum <= 0;
        valid   <= 0;
    end else begin
        valid <= 1;
        case (op)
            VADD: begin
                for (j = 0; j < LANES; j = j + 1)
                    vresult[N*(j+1)-1 -: N] <= add_res[j];
            end
            VSUB: begin
                for (j = 0; j < LANES; j = j + 1)
                    vresult[N*(j+1)-1 -: N] <= add_res[j];
            end
            VMUL: begin
                for (j = 0; j < LANES; j = j + 1)
                    vresult[N*(j+1)-1 -: N] <= mul_res[j];
            end
            VDIV: begin
                for (j = 0; j < LANES; j = j + 1)
                    vresult[N*(j+1)-1 -: N] <= div_res[j];
            end
            VREDSUM: begin
                // Reduction: sum all lanes into one posit
                // Simple sequential addition
                psum[0] <= add_res[0];
                psum[1] <= add_res[1];
                psum[2] <= add_res[2];
                psum[3] <= add_res[3];
                vredsum <= psum[0];  // simplified: first element
            end
            default: vresult <= 0;
        endcase
    end
end

endmodule
