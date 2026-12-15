`timescale 1ns / 1ps

module interrupt_controller (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [7:0]  PADDR,
    input  logic [31:0] PWDATA,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    output logic        PSLVERR,
    input  logic [1:0]  irq_sources,
    output logic        IRQ_OUT
);
    logic [1:0] irq_enable, irq_pending;
    logic global_enable;
    wire write_en = PSEL && PENABLE && PWRITE;

    assign PREADY = 1'b1;
    assign IRQ_OUT = global_enable & (|(irq_pending & irq_enable));

    always_comb begin
        PRDATA = 32'h00000000;
        PSLVERR = 1'b0;
        if (PSEL) begin
            case (PADDR)
                8'h00: PRDATA = {30'b0, irq_enable};
                8'h04: PRDATA = {30'b0, irq_pending};
                8'h08: PRDATA = 32'h00000000;
                8'h0C: PRDATA = {31'b0, global_enable};
                default: PSLVERR = 1'b1;
            endcase
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            irq_enable <= 2'b00;
            irq_pending <= 2'b00;
            global_enable <= 1'b0;
        end else begin
            if (write_en) begin
                case (PADDR)
                    8'h00: irq_enable <= PWDATA[1:0];
                    8'h08: irq_pending <= irq_pending & ~PWDATA[1:0];
                    8'h0C: global_enable <= PWDATA[0];
                    default: ;
                endcase
            end
            irq_pending <= (irq_pending & ~((write_en && PADDR == 8'h08) ? PWDATA[1:0] : 2'b00)) | irq_sources;
        end
    end
endmodule
