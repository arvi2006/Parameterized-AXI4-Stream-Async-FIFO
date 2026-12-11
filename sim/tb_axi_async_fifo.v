
`timescale 1ns / 1ps

module tb_axi_async_fifo;

    parameter DATA_WIDTH = 32;
    parameter ADDR_WIDTH = 4;
    parameter DEPTH      = 1 << ADDR_WIDTH;

    // AXI4-Stream Slave (Write Domain - 100 MHz -> 10ns period)
    reg                   s_axis_aclk;
    reg                   s_axis_aresetn;
    reg  [DATA_WIDTH-1:0] s_axis_tdata;
    reg                   s_axis_tvalid;
    wire                  s_axis_tready;

    // AXI4-Stream Master (Read Domain - 66.67 MHz -> 15ns period)
    reg                   m_axis_aclk;
    reg                   m_axis_aresetn;
    wire [DATA_WIDTH-1:0] m_axis_tdata;
    wire                  m_axis_tvalid;
    reg                   m_axis_tready;

    // Scoreboard Queue to store expected data
    reg [DATA_WIDTH-1:0] expected_queue [0:255];
    integer wr_ptr = 0;
    integer rd_ptr = 0;
    integer errors = 0;

    // Instantiate DUT
    axi_async_fifo_top #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .s_axis_aclk    (s_axis_aclk),
        .s_axis_aresetn (s_axis_aresetn),
        .s_axis_tdata   (s_axis_tdata),
        .s_axis_tvalid  (s_axis_tvalid),
        .s_axis_tready  (s_axis_tready),

        .m_axis_aclk    (m_axis_aclk),
        .m_axis_aresetn (m_axis_aresetn),
        .m_axis_tdata   (m_axis_tdata),
        .m_axis_tvalid  (m_axis_tvalid),
        .m_axis_tready  (m_axis_tready)
    );

    // Asynchronous Clocks Generation
    initial s_axis_aclk = 0;
    always #5 s_axis_aclk = ~s_axis_aclk;     // 100 MHz

    initial m_axis_aclk = 0;
    always #7.5 m_axis_aclk = ~m_axis_aclk;   // 66.67 MHz

    // Write Process (Producer) - Race-free AXI4-Stream Master BFM
    integer i;
    initial begin
        s_axis_aresetn = 0;
        s_axis_tdata   = 0;
        s_axis_tvalid  = 0;

        #30 s_axis_aresetn = 1;
        @(posedge s_axis_aclk);

        // Burst Write 40 words (exceeds FIFO depth of 16 to test backpressure/full)
        for (i = 1; i <= 40; i = i + 1) begin
            #1; // Drive signals slightly after posedge to avoid delta-cycle race
            s_axis_tvalid = 1'b1;
            s_axis_tdata  = 32'hA000_0000 + i;

            // Wait for rising clock edge where both TVALID and TREADY are high
            @(posedge s_axis_aclk);
            while (!s_axis_tready) begin
                @(posedge s_axis_aclk);
            end

            expected_queue[wr_ptr] = 32'hA000_0000 + i;
            wr_ptr = wr_ptr + 1;
        end

        #1;
        s_axis_tvalid = 1'b0;
    end

    // Read Process (Consumer) with randomized backpressure
    initial begin
        m_axis_aresetn = 0;
        m_axis_tready  = 0;

        #40 m_axis_aresetn = 1;

        while (rd_ptr < 40) begin
            @(posedge m_axis_aclk);
            // Sample handshake right on the clock edge before changing tready
            if (m_axis_tvalid && m_axis_tready) begin
                if (m_axis_tdata !== expected_queue[rd_ptr]) begin
                    $display("ERROR at word %0d: Expected %h, Got %h", rd_ptr, expected_queue[rd_ptr], m_axis_tdata);
                    errors = errors + 1;
                end else begin
                    $display("PASS  at word %0d: Matched %h", rd_ptr, m_axis_tdata);
                end
                rd_ptr = rd_ptr + 1;
            end

            #1;
            // Randomize m_axis_tready to simulate realistic downstream backpressure
            m_axis_tready = ($random % 2);
        end

        #50;
        if (errors == 0)
            $display("\n=== SIMULATION PASSED: 40/40 WORDS TRANSFERRED WITH 0 ERRORS ===\n");
        else
            $display("\n=== SIMULATION FAILED WITH %0d ERRORS ===\n", errors);

        $finish;
    end

endmodule
