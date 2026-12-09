// tb_data_mem.sv
// Self-checking testbench for data_mem.sv. Prints one line per check.

`timescale 1ns / 1ps

module tb_data_mem;

    logic        clk = 0;
    always #5 clk = ~clk;              // 10 ns clock period

    logic        we;
    logic [31:0] addr, wdata, rdata;

    int errors = 0;
    int tests  = 0;

    data_mem dut (
        .clk(clk), .we(we), .addr(addr), .wdata(wdata), .rdata(rdata)
    );

    task automatic check(input string what, input logic [31:0] got, expected);
        tests++;
        if (got !== expected) begin
            errors++;
            $display("%2d FAIL  %-36s got %h  expected %h", tests, what, got, expected);
        end else
            $display("%2d ok    %-36s = %h", tests, what, got);
    endtask

    // Write one word: set inputs, then let one rising edge pass
    task automatic write_word(input logic [31:0] a, input logic [31:0] d, input logic en);
        @(negedge clk);
        we = en; addr = a; wdata = d;
        @(negedge clk);
        we = 0;
    endtask

    // Read is combinational: set the address, wait 1 ns, look at rdata
    task automatic read_word(input logic [31:0] a);
        addr = a;
        #1;
    endtask

    initial begin
        we = 0; addr = 0; wdata = 0;
        @(negedge clk);

        // 1-2: memory starts at zero (no INIT_FILE given)
        read_word(32'h0000_0000);
        check("word 0 starts at 0",                 rdata, 32'd0);
        read_word(32'h0000_03FC);
        check("word 255 starts at 0",               rdata, 32'd0);

        // 3: write then read word 4 (byte address 0x10)
        write_word(32'h0000_0010, 32'hCAFE_F00D, 1);
        read_word(32'h0000_0010);
        check("write/read word 4 (addr 0x10)",      rdata, 32'hCAFE_F00D);

        // 4: neighbouring word is untouched
        read_word(32'h0000_0014);
        check("word 5 untouched",                   rdata, 32'd0);

        // 5: no write when we = 0
        write_word(32'h0000_0010, 32'h0BAD_0BAD, 0);
        read_word(32'h0000_0010);
        check("word 4 unchanged when we = 0",       rdata, 32'hCAFE_F00D);

        // 6-8: misaligned addresses map to the same word (addr[1:0] ignored)
        read_word(32'h0000_0011);
        check("misaligned addr 0x11 -> word 4",     rdata, 32'hCAFE_F00D);
        read_word(32'h0000_0012);
        check("misaligned addr 0x12 -> word 4",     rdata, 32'hCAFE_F00D);
        read_word(32'h0000_0013);
        check("misaligned addr 0x13 -> word 4",     rdata, 32'hCAFE_F00D);

        // 9-10: out-of-range addresses wrap (addr[31:10] ignored)
        read_word(32'h0000_0410);
        check("addr 0x410 wraps to word 4",         rdata, 32'hCAFE_F00D);
        read_word(32'hFFFF_FC10);
        check("addr 0xFFFFFC10 wraps to word 4",    rdata, 32'hCAFE_F00D);

        // 11: last word (255, byte address 0x3FC)
        write_word(32'h0000_03FC, 32'h1234_5678, 1);
        read_word(32'h0000_03FC);
        check("write/read last word 255",           rdata, 32'h1234_5678);

        // 12: first word (0)
        write_word(32'h0000_0000, 32'hA5A5_A5A5, 1);
        read_word(32'h0000_0000);
        check("write/read first word 0",            rdata, 32'hA5A5_A5A5);

        // 13: overwrite
        write_word(32'h0000_0010, 32'h0000_0001, 1);
        read_word(32'h0000_0010);
        check("word 4 overwritten",                 rdata, 32'h0000_0001);

        $display("--------------------------------------------------");
        if (errors == 0)
            $display("DATA MEMORY TEST PASSED: %0d of %0d checks", tests, tests);
        else
            $display("DATA MEMORY TEST FAILED: %0d of %0d checks failed", errors, tests);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule