// cpu_single_cycle.sv
// Top level of the single-cycle 32-bit processor.
// Every instruction (including MUL and DIV) completes in one clock cycle.
//
// Per cycle: fetch at PC -> decode -> read registers -> ALU -> data memory
// -> write back, and PC is updated on the rising edge.
//
// HALT: when HALT executes, the PC stops advancing and no further register or
// memory writes happen. HALT itself counts as a completed instruction.

module cpu_single_cycle
    import isa_pkg::*;
#(
    parameter IMEM_FILE = "",
    parameter DMEM_FILE = ""
) (
    input  logic        clk,
    input  logic        rst,            // synchronous, active high

    // Status and performance counters
    output logic        halted,
    output logic [31:0] pc_out,         // after HALT this is the HALT address
    output logic [31:0] cycle_count,
    output logic [31:0] instr_count,

    // Debug port: read any register (used by the board display)
    input  logic [4:0]  dbg_reg_addr,
    output logic [31:0] dbg_reg_data
);

    // ------------------------------------------------------------ fetch
    logic [31:0] pc, pc_next, instr;

    instr_mem #(.INIT_FILE(IMEM_FILE)) u_imem (
        .addr  (pc),
        .instr (instr)
    );

    // ------------------------------------------------------------ decode
    logic [5:0]  opcode;
    logic [4:0]  rs1, rt, rd, waddr;
    logic [31:0] imm_sext, jump_target;

    assign opcode      = instr[31:26];
    assign rs1         = instr[25:21];
    assign rt          = instr[20:16];
    assign rd          = instr[15:11];
    assign imm_sext    = {{16{instr[15]}}, instr[15:0]};
    assign jump_target = {4'b0000, instr[25:0], 2'b00};

    logic    reg_write, dest_is_rd, alu_src_imm, mem_write, mem_to_reg;
    logic    branch_eq, branch_ne, jump, halt;
    alu_op_t alu_op;

    control u_ctrl (
        .opcode      (opcode),
        .reg_write   (reg_write),
        .dest_is_rd  (dest_is_rd),
        .alu_src_imm (alu_src_imm),
        .alu_op      (alu_op),
        .mem_write   (mem_write),
        .mem_to_reg  (mem_to_reg),
        .branch_eq   (branch_eq),
        .branch_ne   (branch_ne),
        .jump        (jump),
        .halt        (halt)
    );

    // ------------------------------------------------------------ register file
    logic [31:0] rdata1, rdata2, wb_data;
    logic        rf_we;

    assign waddr = dest_is_rd ? rd : rt;
    assign rf_we = reg_write & ~halted;

    regfile u_rf (
        .clk      (clk),
        .rst      (rst),
        .raddr1   (rs1),
        .rdata1   (rdata1),
        .raddr2   (rt),
        .rdata2   (rdata2),
        .we       (rf_we),
        .waddr    (waddr),
        .wdata    (wb_data),
        .dbg_addr (dbg_reg_addr),
        .dbg_data (dbg_reg_data)
    );

    // ------------------------------------------------------------ execute
    logic [31:0] alu_b, alu_y;

    assign alu_b = alu_src_imm ? imm_sext : rdata2;

    alu u_alu (
        .a  (rdata1),
        .b  (alu_b),
        .op (alu_op),
        .y  (alu_y)
    );

    // ------------------------------------------------------------ memory
    logic [31:0] dmem_rdata;
    logic        dm_we;

    assign dm_we = mem_write & ~halted & ~rst;

    data_mem #(.INIT_FILE(DMEM_FILE)) u_dmem (
        .clk   (clk),
        .we    (dm_we),
        .addr  (alu_y),
        .wdata (rdata2),
        .rdata (dmem_rdata)
    );

    // ------------------------------------------------------------ write back
    assign wb_data = mem_to_reg ? dmem_rdata : alu_y;

    // ------------------------------------------------------------ next PC
    logic branch_taken;

    assign branch_taken = (branch_eq & (rdata1 == rdata2)) |
                          (branch_ne & (rdata1 != rdata2));

    always_comb begin
        if (halt)
            pc_next = pc;                          // stay on HALT
        else if (jump)
            pc_next = jump_target;
        else if (branch_taken)
            pc_next = pc + {imm_sext[29:0], 2'b00};  // PC_branch + offset * 4
        else
            pc_next = pc + 32'd4;
    end

    // ------------------------------------------------------------ state update
    always_ff @(posedge clk) begin
        if (rst) begin
            pc          <= 32'd0;
            halted      <= 1'b0;
            cycle_count <= 32'd0;
            instr_count <= 32'd0;
        end else if (!halted) begin
            pc          <= pc_next;
            cycle_count <= cycle_count + 32'd1;
            instr_count <= instr_count + 32'd1;   // one instruction per cycle
            if (halt)
                halted <= 1'b1;
        end
    end

    assign pc_out = pc;

endmodule