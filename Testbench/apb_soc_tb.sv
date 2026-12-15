`timescale 1ns / 1ps

module tb;
    logic PCLK, PRESETn;
    logic [31:0] PADDR, PWDATA;
    logic PWRITE, PSEL, PENABLE;
    logic [31:0] PRDATA;
    logic PREADY, PSLVERR;
    logic [7:0] gpio_in, gpio_out;
    logic IRQ_OUT;
    logic [31:0] read_data;

    apb_soc_top DUT (
        .PCLK(PCLK), .PRESETn(PRESETn), .PADDR(PADDR), .PWDATA(PWDATA),
        .PWRITE(PWRITE), .PSEL(PSEL), .PENABLE(PENABLE), .PRDATA(PRDATA),
        .PREADY(PREADY), .PSLVERR(PSLVERR), .gpio_in(gpio_in),
        .gpio_out(gpio_out), .IRQ_OUT(IRQ_OUT)
    );

    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK;
    end

    task automatic apb_write(input logic [31:0] address, input logic [31:0] data);
        @(negedge PCLK);
        PSEL = 1'b1; PENABLE = 1'b0; PWRITE = 1'b1;
        PADDR = address; PWDATA = data;
        @(negedge PCLK);
        PENABLE = 1'b1;
        @(posedge PCLK);
        if (!PREADY) $fatal(1, "APB write did not complete");
        if (PSLVERR) $fatal(1, "APB write error at address %h", address);
        @(negedge PCLK);
        PSEL = 1'b0; PENABLE = 1'b0; PWRITE = 1'b0;
    endtask

    task automatic apb_read(input logic [31:0] address, output logic [31:0] data);
        @(negedge PCLK);
        PSEL = 1'b1; PENABLE = 1'b0; PWRITE = 1'b0; PADDR = address;
        @(negedge PCLK);
        PENABLE = 1'b1;
        @(posedge PCLK);
        if (!PREADY) $fatal(1, "APB read did not complete");
        if (PSLVERR) $fatal(1, "APB read error at address %h", address);
        data = PRDATA;
        @(negedge PCLK);
        PSEL = 1'b0; PENABLE = 1'b0;
    endtask

    initial begin
        PRESETn = 0;
        PADDR = 0; PWDATA = 0; PWRITE = 0; PSEL = 0; PENABLE = 0;
        gpio_in = 0;
        $display("--------------------------------");
        $display("APB SoC Testbench Started");
        $display("--------------------------------");
        repeat (3) @(negedge PCLK);
        PRESETn = 1;
        repeat (2) @(negedge PCLK);

        $display("\nTEST 1: GPIO");
        apb_write(32'h40000004, 32'h0000000F);
        apb_write(32'h40000000, 32'h00000005);
        apb_read(32'h40000000, read_data);
        if (read_data !== 32'h00000005) $fatal(1, "GPIO DATA_OUT test failed");
        if (gpio_out !== 8'h05) $fatal(1, "GPIO output pin test failed");
        $display("GPIO test PASSED");

        $display("\nTEST 2: GPIO Interrupt");
        apb_write(32'h4000000C, 32'h00000001);
        apb_write(32'h40000200, 32'h00000001);
        apb_write(32'h4000020C, 32'h00000001);
        apb_write(32'h40000004, 32'h00000000);
        @(negedge PCLK); gpio_in = 8'h01;
        repeat (3) @(negedge PCLK);
        if (IRQ_OUT !== 1'b1) $fatal(1, "GPIO interrupt test failed");
        $display("GPIO interrupt test PASSED");
        apb_write(32'h40000010, 32'h00000001);
        apb_write(32'h40000208, 32'h00000001);

        $display("\nTEST 3: Timer");
        apb_write(32'h40000200, 32'h00000002);
        apb_write(32'h40000100, 32'd5);
        apb_write(32'h40000108, 32'h00000007);
        repeat (12) @(negedge PCLK);
        apb_read(32'h4000010C, read_data);
        if (read_data[0] !== 1'b1) $fatal(1, "Timer expiration test failed");
        if (IRQ_OUT !== 1'b1) $fatal(1, "Timer interrupt test failed");
        $display("Timer test PASSED");
        $display("Timer interrupt test PASSED");

        $display("\nTEST 4: Interrupt Controller");
        apb_read(32'h40000204, read_data);
        if (read_data[1] !== 1'b1) $fatal(1, "Timer IRQ pending test failed");
        $display("Interrupt controller test PASSED");

        $display("\nTEST 5: Invalid Address");
        @(negedge PCLK);
        PSEL = 1; PENABLE = 0; PWRITE = 0; PADDR = 32'h40000300;
        @(negedge PCLK);
        PENABLE = 1;
        #1;
        if (PSLVERR !== 1'b1) $fatal(1, "Invalid address test failed");
        @(negedge PCLK);
        PSEL = 0; PENABLE = 0;
        $display("Invalid address test PASSED");

        $display("\n--------------------------------");
        $display("ALL TESTS COMPLETED");
        $display("--------------------------------");
        #20;
        $finish;
    end
endmodule
