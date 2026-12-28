// PALU - Posit Arithmetic Logic Unit
// Supports 16-bit posit numbers (es=2)
// Operations: ADD, SUB, COMPARE
// Based on: A RISC-V Domain-Specific Processor for DL-Based CE (IEEE TCAS-I 2025)

module palu #(
    parameter N  = 16,  // posit word size
    parameter ES = 2    // exponent size
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [1:0]  op,      // 00=ADD, 01=SUB, 10=CMP
    input  wire [N-1:0] a,
    input  wire [N-1:0] b,
    output reg  [N-1:0] result,
    output reg          valid
);

// Operation codes
localparam ADD = 2'b00;
localparam SUB = 2'b01;
localparam CMP = 2'b10;

// Special values
localparam ZERO = 16'h0000;
localparam NANN = 16'h8000;  // NaR (Not a Real)

// Internal signals
reg sign_a, sign_b, sign_r;
reg [13:0] abs_a, abs_b;
reg [13:0] abs_b_op;  // b after applying SUB

always @(posedge clk or posedge rst) begin
    if (rst) begin
        result <= 0;
        valid  <= 0;
    end else begin
        valid <= 1;

        // Handle special cases
        if (a == NANN || b == NANN) begin
            result <= NANN;
        end
        else if (op == CMP) begin
            // Signed comparison — posit numbers are ordered like integers
            result <= ($signed(a) > $signed(b)) ? 16'h0001 : 16'h0000;
        end
        else begin
            sign_a = a[N-1];
            sign_b = b[N-1];
            abs_a  = a[N-2:0];  // magnitude bits

            // For subtraction, flip sign of b
            if (op == SUB)
                abs_b_op = (~b[N-2:0]) + 1;  // 2's complement of magnitude
            else
                abs_b_op = b[N-2:0];

            // Handle zero cases
            if (a == ZERO) begin
                result <= (op == SUB) ? (~b + 1) : b;
            end
            else if (b == ZERO) begin
                result <= a;
            end
            else begin
                // Same sign addition
                if (sign_a == sign_b && op == ADD) begin
                    // Add magnitudes, keep sign
                    result <= {sign_a, (abs_a + abs_b_op) & 14'h3FFF};
                end
                // Different sign or subtraction
                else begin
                    if (abs_a >= abs_b_op) begin
                        sign_r = sign_a;
                        result <= {sign_r, (abs_a - abs_b_op) & 14'h3FFF};
                    end else begin
                        sign_r = ~sign_a;
                        result <= {sign_r, (abs_b_op - abs_a) & 14'h3FFF};
                    end
                end
            end
        end
    end
end

endmodule
