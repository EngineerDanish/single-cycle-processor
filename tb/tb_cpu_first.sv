// tb_cpu_first.sv
// First full-processor test. Runs programs/first_program (MOV, MOV, ADD, HALT),
// prints what happens in every clock cycle, then checks the final state.
// IMEM_FILE must be the absolute path on your machine.

`timescale 1ns / 1ps

module tb_cpu_first;

    parameter IMEM_FILE =
        "/home/danish/Projects/Main_Projects/Processor_Design/single-cycle-processor/programs/first_program/program.mem";

    localparam int MAX_CYCLES = 100;      // safety limit in case HALT is never reached

    logic        clk = 0;
    logic        rst;
    logic        halted;
    logic [31:0] pc_out, cycle_count, instr_count, dbg_reg_data;

    always #5 clk = ~clk;                 // 10 ns clock period

    cpu_single_cycle #(.IMEM_FILE(IMEM_FILE)) dut (
        .clk          (clk),
        .rst          (rst),
        .halted       (halted),
        .pc_out       (pc_out),
        .cycle_count  (cycle_count),
        .instr_count  (instr_count),
        .dbg_reg_addr (5'd0),
        .dbg_reg_data (dbg_reg_data)
    );

    int errors = 0;
    int tests  = 0;

    task automatic check(input string what, input logic [31:0] got, expected);
        tests++;
        if (got !== expected) begin
            errors++;
            $display("FAIL  %-26s got %h (%0d)  expected %h (%0d)",
                     what, got, $signed(got), expected, $signed(expected));
        end else
            $display("ok    %-26s = %h (%0d)", what, got, $signed(got));
    endtask

    // Cycle trace: in the middle of each cycle, print the instruction being
    // executed and what it is about to write. Writes happen at the next rising edge.
    always @(negedge clk) begin
        if (!rst && !halted) begin
            if (dut.rf_we && dut.waddr != 5'd0)
                $display("cycle %2d  PC=%h  instr=%h  writes R%0d = %h (%0d)",
                         cycle_count + 1, dut.pc, dut.instr,
                         dut.waddr, dut.wb_data, $signed(dut.wb_data));
            else
                $display("cycle %2d  PC=%h  instr=%h  (no register write)",
                         cycle_count + 1, dut.pc, dut.instr);
        end
    end

    initial begin
        // Reset for two cycles
        rst = 1;
        repeat (2) @(posedge clk);
        #1 rst = 0;

        $display("--------------------------------------------------------");

        // Run until HALT, with a safety limit
        for (int c = 0; c < MAX_CYCLES && !halted; c++)
            @(posedge clk);
        if (!halted) begin
            $display("FAIL  processor did not halt within %0d cycles", MAX_CYCLES);
            $finish;
        end
        #1;

        $display("--------------------------------------------------------");
        check("R1",                     dut.u_rf.regs[1], 32'd5);
        check("R2",                     dut.u_rf.regs[2], 32'd7);
        check("R3",                     dut.u_rf.regs[3], 32'd12);
        check("R4 (never written)",     dut.u_rf.regs[4], 32'd0);
        check("halted",                 {31'd0, halted},  32'd1);
        check("HALT address",           pc_out,           32'h0000_000C);
        check("instructions completed", instr_count,      32'd4);
        check("cycles",                 cycle_count,      32'd4);

        $display("--------------------------------------------------------");
        if (errors == 0)
            $display("FIRST PROGRAM TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("FIRST PROGRAM TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------------------------");
        $finish;
    end

endmodule