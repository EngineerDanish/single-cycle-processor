// divider_comb.sv
// Combinational 32-bit signed divider (restoring division, fully unrolled).
// Quotient is rounded toward zero; the remainder is discarded.
// Special cases from the ISA spec are detected directly:
//   divisor = 0            -> 0xFFFFFFFF
//   0x80000000 / -1        -> 0x80000000
// This is a long combinational path (32 subtract stages). It is expected to
// set the clock period of the single-cycle processor.

module divider_comb (
    input  logic [31:0] dividend,
    input  logic [31:0] divisor,
    output logic [31:0] quotient
);

    logic [31:0] a_mag, b_mag;   // magnitudes of the operands
    logic [31:0] q_mag;          // unsigned quotient of the magnitudes
    logic [32:0] rem;            // partial remainder, one bit wider than the divisor
    logic        negate;         // result is negative when operand signs differ

    always_comb begin
        // Magnitudes. For 0x80000000 the two's complement gives 0x80000000 again,
        // which is the correct unsigned magnitude.
        a_mag  = dividend[31] ? (~dividend + 32'd1) : dividend;
        b_mag  = divisor[31]  ? (~divisor  + 32'd1) : divisor;
        negate = dividend[31] ^ divisor[31];

        // Restoring division, one quotient bit per step, MSB first
        rem   = 33'd0;
        q_mag = 32'd0;
        for (int i = 31; i >= 0; i--) begin
            rem = {rem[31:0], a_mag[i]};
            if (rem >= {1'b0, b_mag}) begin
                rem      = rem - {1'b0, b_mag};
                q_mag[i] = 1'b1;
            end
        end

        // Apply sign, then the special cases from the ISA spec
        if (divisor == 32'd0)
            quotient = 32'hFFFF_FFFF;
        else if (dividend == 32'h8000_0000 && divisor == 32'hFFFF_FFFF)
            quotient = 32'h8000_0000;
        else if (negate)
            quotient = ~q_mag + 32'd1;
        else
            quotient = q_mag;
    end

endmodule