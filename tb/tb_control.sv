// tb_control.sv
// Self-checking testbench for control.sv.
// Applies every opcode (plus two undefined ones) and checks all control signals.
// Prints one line per opcode.

`timescale 1ns / 1ps

module tb_control;
    import isa_pkg::*;

    logic [5:0] opcode;
    logic       reg_write, dest_is_rd, alu_src_imm, mem_write, mem_to_reg;
    logic       branch_eq, branch_ne, jump, halt;
    alu_op_t    alu_op;

    int errors = 0;
    int tests  = 0;

    control dut (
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

    // Expected flags, in this order:
    //   RW = reg_write, RD = dest_is_rd, IM = alu_src_imm, MW = mem_write,
    //   MR = mem_to_reg, BE = branch_eq, BN = branch_ne, J = jump, H = halt
    task automatic check(input string name, input logic [5:0] op,
                         input logic [8:0] exp_flags, input alu_op_t exp_alu);
        logic [8:0] flags;
        alu_op_t    got_alu, want_alu;
        opcode = op;
        #1;
        flags    = {reg_write, dest_is_rd, alu_src_imm, mem_write, mem_to_reg,
                    branch_eq, branch_ne, jump, halt};
        got_alu  = alu_op;
        want_alu = exp_alu;
        tests++;
        if (flags !== exp_flags || got_alu !== want_alu) begin
            errors++;
            $display("%2d FAIL  %-6s op=%h  flags=%b alu=%-7s  expected flags=%b alu=%s",
                     tests, name, op, flags, got_alu.name(), exp_flags, want_alu.name());
        end else
            $display("%2d ok    %-6s op=%h  flags=%b alu=%s", tests, name, op, flags, got_alu.name());
    endtask

    initial begin
        $display("flags = RW RD IM MW MR BE BN J H");
        $display("--------------------------------------------------");
        //                                 RW RD IM MW MR BE BN J H
        check("NOP",   OP_NOP,   9'b0_0_0_0_0_0_0_0_0, ALU_ADD);
        check("ADD",   OP_ADD,   9'b1_1_0_0_0_0_0_0_0, ALU_ADD);
        check("SUB",   OP_SUB,   9'b1_1_0_0_0_0_0_0_0, ALU_SUB);
        check("MUL",   OP_MUL,   9'b1_1_0_0_0_0_0_0_0, ALU_MUL);
        check("DIV",   OP_DIV,   9'b1_1_0_0_0_0_0_0_0, ALU_DIV);
        check("AND",   OP_AND,   9'b1_1_0_0_0_0_0_0_0, ALU_AND);
        check("OR",    OP_OR,    9'b1_1_0_0_0_0_0_0_0, ALU_OR);
        check("XOR",   OP_XOR,   9'b1_1_0_0_0_0_0_0_0, ALU_XOR);
        check("NOT",   OP_NOT,   9'b1_1_0_0_0_0_0_0_0, ALU_NOT);
        check("SLL",   OP_SLL,   9'b1_0_1_0_0_0_0_0_0, ALU_SLL);
        check("SRL",   OP_SRL,   9'b1_0_1_0_0_0_0_0_0, ALU_SRL);
        check("SRA",   OP_SRA,   9'b1_0_1_0_0_0_0_0_0, ALU_SRA);
        check("LOAD",  OP_LOAD,  9'b1_0_1_0_1_0_0_0_0, ALU_ADD);
        check("STORE", OP_STORE, 9'b0_0_1_1_0_0_0_0_0, ALU_ADD);
        check("MOV",   OP_MOV,   9'b1_0_1_0_0_0_0_0_0, ALU_ADD);
        check("JUMP",  OP_JUMP,  9'b0_0_0_0_0_0_0_1_0, ALU_ADD);
        check("BEQ",   OP_BEQ,   9'b0_0_0_0_0_1_0_0_0, ALU_ADD);
        check("BNE",   OP_BNE,   9'b0_0_0_0_0_0_1_0_0, ALU_ADD);
        check("HALT",  OP_HALT,  9'b0_0_0_0_0_0_0_0_1, ALU_ADD);

        // Undefined opcodes must behave exactly like NOP
        check("undef", 6'h05,    9'b0_0_0_0_0_0_0_0_0, ALU_ADD);
        check("undef", 6'h3E,    9'b0_0_0_0_0_0_0_0_0, ALU_ADD);

        $display("--------------------------------------------------");
        if (errors == 0)
            $display("CONTROL UNIT TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("CONTROL UNIT TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule