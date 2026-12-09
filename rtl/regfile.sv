// regfile.sv
// 32 x 32-bit register file built from flip-flops.
// - Two asynchronous read ports (rs1, rt) and one synchronous write port.
// - R0 always reads as zero; writes to R0 are ignored.
// - Synchronous active-high reset clears R1 to R31 (ISA spec section 9.1).
// - A third read port (dbg) lets the board show any register on the display.

module regfile (
    input  logic        clk,
    input  logic        rst,

    input  logic [4:0]  raddr1,
    output logic [31:0] rdata1,
    input  logic [4:0]  raddr2,
    output logic [31:0] rdata2,

    input  logic        we,
    input  logic [4:0]  waddr,
    input  logic [31:0] wdata,

    input  logic [4:0]  dbg_addr,
    output logic [31:0] dbg_data
);

    logic [31:0] regs [31:0];

    always_ff @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < 32; i++)
                regs[i] <= 32'd0;
        end else if (we && waddr != 5'd0) begin
            regs[waddr] <= wdata;
        end
    end

    assign rdata1   = (raddr1   == 5'd0) ? 32'd0 : regs[raddr1];
    assign rdata2   = (raddr2   == 5'd0) ? 32'd0 : regs[raddr2];
    assign dbg_data = (dbg_addr == 5'd0) ? 32'd0 : regs[dbg_addr];

endmodule