// SPAU - Scalar Posit Arithmetic Unit
// Combines PALU + PMUL + PDIV
// Based on: IEEE TCAS-I 2025

module spau #(
    parameter N  = 16,
    parameter ES = 2
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [2:0]  op,      // 000=ADD, 001=SUB, 010=CMP, 011=MUL, 100=DIV
    input  wire [N-1:0] a,
    input  wire [N-1:0] b,
    output reg  [N-1:0] result,
    output reg          valid
);

// Operation codes
localparam PADD = 3'b000;
localparam PSUB = 3'b001;
localparam PSLT = 3'b010;
localparam PMUL = 3'b011;
localparam PDIV = 3'b100;

// Wires from subunits
wire [N-1:0] palu_result, pmul_result, pdiv_result;
wire         palu_valid,  pmul_valid,  pdiv_valid;

// PALU op mapping: 00=ADD, 01=SUB, 10=CMP
wire [1:0] palu_op = (op == PADD) ? 2'b00 :
                     (op == PSUB) ? 2'b01 :
                     (op == PSLT) ? 2'b10 : 2'b00;

// Instantiate subunits
palu #(.N(N), .ES(ES)) u_palu (
    .clk(clk), .rst(rst),
    .op(palu_op),
    .a(a), .b(b),
    .result(palu_result),
    .valid(palu_valid)
);

pmul #(.N(N), .ES(ES)) u_pmul (
    .clk(clk), .rst(rst),
    .a(a), .b(b),
    .result(pmul_result),
    .valid(pmul_valid)
);

pdiv #(.N(N), .ES(ES)) u_pdiv (
    .clk(clk), .rst(rst),
    .a(a), .b(b),
    .result(pdiv_result),
    .valid(pdiv_valid)
);

// Output mux
always @(posedge clk or posedge rst) begin
    if (rst) begin
        result <= 0;
        valid  <= 0;
    end else begin
        case (op)
            PADD: begin result <= palu_result; valid <= palu_valid; end
            PSUB: begin result <= palu_result; valid <= palu_valid; end
            PSLT: begin result <= palu_result; valid <= palu_valid; end
            PMUL: begin result <= pmul_result; valid <= pmul_valid; end
            PDIV: begin result <= pdiv_result; valid <= pdiv_valid; end
            default: begin result <= 0; valid <= 0; end
        endcase
    end
end

endmodule
