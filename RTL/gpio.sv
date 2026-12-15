`timescale 1ns / 1ps

module gpio (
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
    input  logic [7:0]  gpio_in,
    output logic [7:0] gpio_out,
    output logic        gpio_irq
);
    logic [7:0] data_out, direction, irq_enable, irq_status;
    logic [7:0] prev_gpio_in, changed_bits;
    wire write_en = PSEL && PENABLE && PWRITE;

    assign PREADY = 1'b1;
    assign gpio_out = data_out & direction;
    assign changed_bits = (gpio_in ^ prev_gpio_in) & ~direction;
    assign gpio_irq = |(irq_status & irq_enable);

    always_comb begin
        PRDATA = 32'h00000000;
        PSLVERR = 1'b0;
        if (PSEL) begin
            case (PADDR)
                8'h00: PRDATA = {24'b0, data_out};
                8'h04: PRDATA = {24'b0, direction};
                8'h08: PRDATA = {24'b0, gpio_in};
                8'h0C: PRDATA = {24'b0, irq_enable};
                8'h10: PRDATA = {24'b0, irq_status};
                default: PSLVERR = 1'b1;
            endcase
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            data_out <= 8'h00;
            direction <= 8'h00;
            irq_enable <= 8'h00;
            irq_status <= 8'h00;
            prev_gpio_in <= 8'h00;
        end else begin
            prev_gpio_in <= gpio_in;
            if (write_en) begin
                case (PADDR)
                    8'h00: data_out <= PWDATA[7:0];
                    8'h04: direction <= PWDATA[7:0];
                    8'h0C: irq_enable <= PWDATA[7:0];
                    8'h10: irq_status <= irq_status & ~PWDATA[7:0];
                    default: ;
                endcase
            end
            if (|changed_bits) begin
                if (write_en && PADDR == 8'h10)
                    irq_status <= (irq_status & ~PWDATA[7:0]) | changed_bits;
                else
                    irq_status <= irq_status | changed_bits;
            end
        end
    end
endmodule
