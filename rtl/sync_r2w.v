`timescale 1ns / 1ps

module sync_r2w #(
    parameter ADDR_WIDTH = 4
)(
    input  wire                wclk,
    input  wire                wrst_n,
    input  wire [ADDR_WIDTH:0] rptr,
    (* ASYNC_REG = "TRUE" *) output reg [ADDR_WIDTH:0] wq2_rptr
);

    (* ASYNC_REG = "TRUE" *) reg [ADDR_WIDTH:0] wq1_rptr;

    always @(posedge wclk or negedge wrst_n) begin
        if (!wrst_n) begin
            {wq2_rptr, wq1_rptr} <= 0;
        end else begin
            {wq2_rptr, wq1_rptr} <= {wq1_rptr, rptr};
        end
    end

endmodule