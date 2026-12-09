// tb_instr_mem.sv
// Self-checking testbench for instr_mem.sv. Prints one line per check.
//
// Loads programs/imem_test/program.mem (built by the assembler from
// imem_test.asm) and checks that each word comes back at the right address.
// IMEM_FILE must be the absolute path on your machine.

`timescale 1ns / 1ps

module tb_instr_mem;

    parameter IMEM_FILE =
        "/home/danish/Projects/Main_Projects/Processor_Design/single-cycle-processor/programs/imem_test/program.mem";

    logic [31:0] addr, instr;          // memory loaded from the program file
    logic [31:0] addr2, instr2;        // memory with no file (default contents)

    int errors = 0;
    int tests  = 0;

    instr_mem #(.INIT_FILE(IMEM_FILE)) dut (.addr(addr), .instr(instr));
    instr_mem                          dut_empty (.addr(addr2), .instr(instr2));

    // Expected machine code for words 0 to 19 (ISA spec section 4.3)
    function automatic logic [31:0] expected(input int i);
        case (i)
             0: return 32'h00000000;   // NOP
             1: return 32'h04221800;   // ADD   R3, R1, R2
             2: return 32'h08612000;   // SUB   R4, R3, R1
             3: return 32'h0C222800;   // MUL   R5, R1, R2
             4: return 32'h10A23000;   // DIV   R6, R5, R2
             5: return 32'h20223800;   // AND   R7, R1, R2
             6: return 32'h24224000;   // OR    R8, R1, R2
             7: return 32'h28224800;   // XOR   R9, R1, R2
             8: return 32'h2C205000;   // NOT   R10, R1
             9: return 32'h402B0004;   // SLL   R11, R1, 4
            10: return 32'h442C0004;   // SRL   R12, R1, 4
            11: return 32'h482D001F;   // SRA   R13, R1, 31
            12: return 32'h602E0008;   // LOAD  R14, 8(R1)
            13: return 32'h644EFFFC;   // STORE R14, -4(R2)
            14: return 32'h680FFFFF;   // MOV   R15, R0, -1
            15: return 32'h6A100064;   // MOV   R16, R16, 100
            16: return 32'h80000010;   // JUMP  0x040
            17: return 32'h8422FFFD;   // BEQ   R1, R2, -3
            18: return 32'h88200005;   // BNE   R1, R0, +5
            19: return 32'hFC000000;   // HALT
            default: return 32'hXXXXXXXX;
        endcase
    endfunction

    task automatic check(input string what, input logic [31:0] got, exp);
        tests++;
        if (got !== exp) begin
            errors++;
            $display("%2d FAIL  %-34s got %h  expected %h", tests, what, got, exp);
        end else
            $display("%2d ok    %-34s = %h", tests, what, got);
    endtask

    initial begin
        addr2 = 0;

        // 1-20: every program word, read at its byte address (PC = 4 x word)
        for (int i = 0; i < 20; i++) begin
            addr = i * 4;
            #1;
            check($sformatf("word %0d at PC %h", i, i * 4), instr, expected(i));
        end

        // 21-22: unused words are filled with HALT by the assembler
        addr = 32'h0000_0050; #1;              // word 20, right after the program
        check("word 20 (padding) = HALT",          instr, 32'hFC00_0000);
        addr = 32'h0000_03FC; #1;              // word 255, the last one
        check("word 255 (padding) = HALT",         instr, 32'hFC00_0000);

        // 23: misaligned PC, low 2 bits ignored
        addr = 32'h0000_0006; #1;
        check("PC 0x006 reads word 1",             instr, 32'h0422_1800);

        // 24: out-of-range PC wraps within 1 KB
        addr = 32'h0000_0404; #1;
        check("PC 0x404 wraps to word 1",          instr, 32'h0422_1800);

        // 25: memory built without a file holds HALT everywhere
        addr2 = 32'h0000_0000; #1;
        check("no file: word 0 = HALT",            instr2, 32'hFC00_0000);

        $display("--------------------------------------------------");
        if (errors == 0)
            $display("INSTRUCTION MEMORY TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("INSTRUCTION MEMORY TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule