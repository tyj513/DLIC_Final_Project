module top (
    input  wire        axi_clk,
    input  wire        axi_reset_n,
    
    // AXI4-Stream 從介面
    input  wire        s_axis_tvalid,
    input  wire [7:0]  s_axis_tdata,
    output wire        s_axis_tready,
    output wire        s_axis_tlast,
    
    // AXI4-Stream 主介面
    output wire        m_axis_tvalid,
    output wire [7:0]  m_axis_tdata,
    input  wire        m_axis_tready,
    
    // 中斷輸出
    output wire        interrupt_out
);

    // 內部訊號
    wire [71:0] pixel_window;
    wire        window_valid;
    wire [7:0]  edge_result;
    wire        edge_valid;
    wire        fifo_prog_full;
    
    // 準備訊號
    assign s_axis_tready = !fifo_prog_full;
    
    // 圖像控制器
    image_controller #(
        .IMAGE_WIDTH(640),
        .DATA_WIDTH(8)
    ) img_ctrl (
        .clk(axi_clk),
        .rst_n(axi_reset_n),
        .pixel_in(s_axis_tdata),
        .pixel_valid_in(s_axis_tvalid),
        .window_out(pixel_window),
        .window_valid_out(window_valid),
        .interrupt(interrupt_out),
        .last_pixel(s_axis_tlast)
    );
    
    // 邊緣檢測卷積
    edge_detection_conv conv_inst (
        .clk(axi_clk),
        .pixel_data_in(pixel_window),
        .pixel_valid_in(window_valid),
        .edge_data_out(edge_result),
        .edge_valid_out(edge_valid)
    );
    
    // 輸出緩衝器
    output_buffer_wrapper output_buf (
        .clk(axi_clk),
        .rst_n(axi_reset_n),
        .data_in(edge_result),
        .valid_in(edge_valid),
        .ready_out(),
        .data_out(m_axis_tdata),
        .valid_out(m_axis_tvalid),
        .ready_in(m_axis_tready),
        .prog_full(fifo_prog_full)
    );

endmodule