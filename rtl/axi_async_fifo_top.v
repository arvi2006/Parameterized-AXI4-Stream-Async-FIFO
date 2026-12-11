
`timescale 1ns / 1ps

module axi_async_fifo_top #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 4   // Depth = 2^4 = 16 words
)(
    // AXI4-Stream Slave Interface (Write Clock Domain)
    input  wire                  s_axis_aclk,
    input  wire                  s_axis_aresetn,
    input  wire [DATA_WIDTH-1:0] s_axis_tdata,
    input  wire                  s_axis_tvalid,
    output wire                  s_axis_tready,

    // AXI4-Stream Master Interface (Read Clock Domain)
    input  wire                  m_axis_aclk,
    input  wire                  m_axis_aresetn,
    output wire [DATA_WIDTH-1:0] m_axis_tdata,
    output wire                  m_axis_tvalid,
    input  wire                  m_axis_tready
);

    wire wfull, rempty;
    wire winc, rinc;

    // AXI4-Stream Handshake Translations
    assign s_axis_tready = !wfull;
    assign winc          = s_axis_tvalid && s_axis_tready;

    assign m_axis_tvalid = !rempty;
    assign rinc          = m_axis_tvalid && m_axis_tready;

    // Core Asynchronous FIFO Instantiation
    async_fifo_core #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_async_fifo_core (
        .wclk   (s_axis_aclk),
        .wrst_n (s_axis_aresetn),
        .winc   (winc),
        .wdata  (s_axis_tdata),
        .wfull  (wfull),

        .rclk   (m_axis_aclk),
        .rrst_n (m_axis_aresetn),
        .rinc   (rinc),
        .rdata  (m_axis_tdata),
        .rempty (rempty)
    );

endmodule