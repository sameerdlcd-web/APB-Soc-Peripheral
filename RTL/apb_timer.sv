`timescale 1ns / 1ps

module apb_timer (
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
    output logic        timer_irq
);
    logic [31:0] timer_load, timer_count;
    logic [2:0] timer_ctrl;
    logic timer_status;
    wire write_en = PSEL && PENABLE && PWRITE;

    assign PREADY = 1'b1;
    assign timer_irq = timer_status & timer_ctrl[2];

    always_comb begin
        PRDATA = 32'h00000000;
        PSLVERR = 1'b0;
        if (PSEL) begin
            case (PADDR)
                8'h00: PRDATA = timer_load;
                8'h04: PRDATA = timer_count;
                8'h08: PRDATA = {29'b0, timer_ctrl};
                8'h0C: PRDATA = {31'b0, timer_status};
                default: PSLVERR = 1'b1;
            endcase
        end
    end

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            timer_load <= 32'd0;
            timer_count <= 32'd0;
            timer_ctrl <= 3'b000;
            timer_status <= 1'b0;
        end else begin
            if (write_en) begin
                case (PADDR)
                    8'h00: timer_load <= PWDATA;
                    8'h08: timer_ctrl <= PWDATA[2:0];
                    8'h0C: if (PWDATA[0]) timer_status <= 1'b0;
                    default: ;
                endcase
            end
            if (timer_ctrl[0]) begin
                if (timer_count == 0) begin
                    timer_status <= 1'b1;
                    if (timer_ctrl[1]) timer_count <= timer_load;
                    else timer_ctrl[0] <= 1'b0;
                end else begin
                    timer_count <= timer_count - 1'b1;
                end
            end
            if (write_en && PADDR == 8'h08 && PWDATA[0] && !timer_ctrl[0])
                timer_count <= timer_load;
        end
    end
endmodule
