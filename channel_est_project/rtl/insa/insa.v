// InSA - Intelligent Systolic Array (4x4)
// Performs matrix-matrix multiplication and supports matrix inversion
// Based on: IEEE TCAS-I 2025

module insa #(
    parameter N    = 16,  // posit word size
    parameter ES   = 2,
    parameter SIZE = 4    // NxN array size
)(
    input  wire              clk,
    input  wire              rst,
    input  wire              start,
    input  wire              op,        // 0=MatMul, 1=MatSub
    input  wire [N*SIZE-1:0] row_in,   // input row (SIZE x posit16)
    input  wire [N*SIZE-1:0] col_in,   // weight col (SIZE x posit16)
    output wire [N*SIZE-1:0] psum_out, // partial sum output row
    output wire              valid
);

// Internal wires connecting PEs
// a_wire[i][j] = horizontal data flow (left to right)
// w_wire[i][j] = vertical weight flow (top to bottom)
// p_wire[i][j] = partial sum flow (top to bottom)

wire [N-1:0] a_wire [0:SIZE][0:SIZE-1];
wire [N-1:0] w_wire [0:SIZE-1][0:SIZE];
wire [N-1:0] p_wire [0:SIZE][0:SIZE-1];
wire         v_wire [0:SIZE-1][0:SIZE-1];

// Connect inputs
genvar i, j;
generate
    for (i = 0; i < SIZE; i = i + 1) begin : row_input
        assign a_wire[0][i] = row_in[N*(i+1)-1 -: N];
        assign w_wire[i][0] = col_in[N*(i+1)-1 -: N];
        assign p_wire[0][i] = {N{1'b0}};  // initial psum = 0
    end
endgenerate

// Generate SIZE x SIZE PE array
generate
    for (i = 0; i < SIZE; i = i + 1) begin : row
        for (j = 0; j < SIZE; j = j + 1) begin : col
            pe #(.N(N), .ES(ES)) u_pe (
                .clk(clk), .rst(rst),
                .enable(start),
                .mode(1'b0),      // posit16 mode
                .op(op),
                .a(a_wire[j][i]),
                .w(w_wire[i][j]),
                .psum_in(p_wire[j][i]),
                .a_out(a_wire[j+1][i]),
                .w_out(w_wire[i][j+1]),
                .psum_out(p_wire[j+1][i]),
                .valid(v_wire[i][j])
            );
        end
    end
endgenerate

// Connect outputs
generate
    for (i = 0; i < SIZE; i = i + 1) begin : col_output
        assign psum_out[N*(i+1)-1 -: N] = p_wire[SIZE][i];
    end
endgenerate

assign valid = v_wire[SIZE-1][SIZE-1];

endmodule
