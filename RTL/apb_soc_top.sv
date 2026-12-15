`timescale 1ns / 1ps

module apb_soc_top (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic [31:0] PADDR,
    input  logic [31:0] PWDATA,
    input  logic        PWRITE,
    input  logic        PSEL,
    input  logic        PENABLE,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    output logic        PSLVERR,
    input  logic [7:0]  gpio_in,
    output logic [7:0]  gpio_out,
    output logic        IRQ_OUT
);
    logic psel_gpio, psel_timer, psel_irq;
    logic [31:0] gpio_rdata, timer_rdata, irq_rdata;
    logic gpio_ready, timer_ready, irq_ready;
    logic gpio_error, timer_error, irq_error;
    logic gpio_irq, timer_irq;
    logic [1:0] irq_sources;

    always_comb begin
        psel_gpio  = 1'b0;
        psel_timer = 1'b0;
        psel_irq   = 1'b0;
        if (PSEL) begin
            case (PADDR[31:8])
                24'h400000: psel_gpio  = 1'b1;
                24'h400001: psel_timer = 1'b1;
                24'h400002: psel_irq   = 1'b1;
                default: ;
            endcase
        end
    end

    gpio u_gpio (
        .PCLK(PCLK), .PRESETn(PRESETn), .PSEL(psel_gpio),
        .PENABLE(PENABLE), .PWRITE(PWRITE), .PADDR(PADDR[7:0]),
        .PWDATA(PWDATA), .PRDATA(gpio_rdata), .PREADY(gpio_ready),
        .PSLVERR(gpio_error), .gpio_in(gpio_in), .gpio_out(gpio_out),
        .gpio_irq(gpio_irq)
    );

    apb_timer u_timer (
        .PCLK(PCLK), .PRESETn(PRESETn), .PSEL(psel_timer),
        .PENABLE(PENABLE), .PWRITE(PWRITE), .PADDR(PADDR[7:0]),
        .PWDATA(PWDATA), .PRDATA(timer_rdata), .PREADY(timer_ready),
        .PSLVERR(timer_error), .timer_irq(timer_irq)
    );

    interrupt_controller u_irq (
        .PCLK(PCLK), .PRESETn(PRESETn), .PSEL(psel_irq),
        .PENABLE(PENABLE), .PWRITE(PWRITE), .PADDR(PADDR[7:0]),
        .PWDATA(PWDATA), .PRDATA(irq_rdata), .PREADY(irq_ready),
        .PSLVERR(irq_error), .irq_sources(irq_sources), .IRQ_OUT(IRQ_OUT)
    );

    assign irq_sources = {timer_irq, gpio_irq};

    always_comb begin
        PRDATA  = 32'h00000000;
        PREADY  = 1'b1;
        PSLVERR = 1'b0;
        if (PSEL) begin
            if (psel_gpio) begin
                PRDATA = gpio_rdata;
                PREADY = gpio_ready;
                PSLVERR = gpio_error;
            end else if (psel_timer) begin
                PRDATA = timer_rdata;
                PREADY = timer_ready;
                PSLVERR = timer_error;
            end else if (psel_irq) begin
                PRDATA = irq_rdata;
                PREADY = irq_ready;
                PSLVERR = irq_error;
            end else begin
                PSLVERR = 1'b1;
            end
        end
    end
endmodule
