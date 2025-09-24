`timescale 1ns / 1ps

module image_controller (
    parameter IMAGE_WIDTH = 640,
    parameter DATA_WIDTH = 8
)(
    input  wire                    clk,
    input  wire                    rst_n,
    input  wire [DATA_WIDTH-1:0]   pixel_in,
    input  wire                    pixel_valid_in,
    output reg  [DATA_WIDTH*9-1:0] window_out,    // 3x3 窗口輸出
    output wire                    window_valid_out,
    output reg                     interrupt,
    output reg                     last_pixel
);

    // 狀態機定義
    typedef enum logic [1:0] {
        IDLE,
        FILLING,
        PROCESSING
    } state_t;
    
    state_t current_state, next_state;
    
    // 內部訊號
    reg [1:0] write_buffer_sel;
    reg [1:0] read_buffer_sel;
    reg [$clog2(IMAGE_WIDTH)-1:0] pixel_count;
    reg [1:0] line_count;
    reg [11:0] total_pixels;
    reg process_enable;
    reg [$clog2(IMAGE_WIDTH)-1:0] read_count;
    
    // 四個線緩衝器的訊號
    wire [DATA_WIDTH*3-1:0] line_data [0:3];
    reg [3:0] write_enables, read_enables;
    
    // 線緩衝器實例化
    genvar i;
    generate
        for (i = 0; i < 4; i++) begin : line_buffers
            line_buffer #(
                .WIDTH(IMAGE_WIDTH),
                .DATA_WIDTH(DATA_WIDTH)
            ) lb_inst (
                .clk(clk),
                .rst_n(rst_n),
                .data_in(pixel_in),
                .write_en(write_enables[i]),
                .read_en(read_enables[i]),
                .data_out(line_data[i])
            );
        end
    endgenerate
    
    // 像素計數器
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            pixel_count <= '0;
        end else if (pixel_valid_in) begin
            pixel_count <= (pixel_count == IMAGE_WIDTH-1) ? '0 : pixel_count + 1'b1;
        end
    end
    
    // 行計數器和寫入緩衝器選擇
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            line_count <= '0;
            write_buffer_sel <= '0;
        end else if (pixel_valid_in && pixel_count == IMAGE_WIDTH-1) begin
            line_count <= line_count + 1'b1;
            write_buffer_sel <= write_buffer_sel + 1'b1;
        end
    end
    
    // 總像素計數（用於判斷何時開始處理）
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            total_pixels <= '0;
        end else begin
            case ({pixel_valid_in, process_enable})
                2'b10: total_pixels <= total_pixels + 1'b1;
                2'b01: total_pixels <= total_pixels - 1'b1;
                default: total_pixels <= total_pixels;
            endcase
        end
    end
    
    // 狀態機
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            current_state <= IDLE;
        end else begin
            current_state <= next_state;
        end
    end
    
    always_comb begin
        next_state = current_state;
        case (current_state)
            IDLE: begin
                if (total_pixels >= IMAGE_WIDTH * 3) begin
                    next_state = PROCESSING;
                end
            end
            PROCESSING: begin
                if (read_count == IMAGE_WIDTH-1) begin
                    next_state = IDLE;
                end
            end
        endcase
    end
    
    // 讀取計數器
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            read_count <= '0;
        end else if (current_state == PROCESSING) begin
            read_count <= (read_count == IMAGE_WIDTH-1) ? '0 : read_count + 1'b1;
        end else begin
            read_count <= '0;
        end
    end
    
    // 讀取緩衝器選擇
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            read_buffer_sel <= '0;
        end else if (current_state == PROCESSING && read_count == IMAGE_WIDTH-1) begin
            read_buffer_sel <= read_buffer_sel + 1'b1;
        end
    end
    
    // 寫入使能控制
    always_comb begin
        write_enables = 4'b0000;
        if (pixel_valid_in) begin
            write_enables[write_buffer_sel] = 1'b1;
        end
    end
    
    // 讀取使能控制
    always_comb begin
        read_enables = 4'b0000;
        process_enable = (current_state == PROCESSING);
        if (process_enable) begin
            case (read_buffer_sel)
                2'b00: read_enables[3:1] = 3'b111;
                2'b01: read_enables = 4'b1110;
                2'b10: read_enables[2:0] = 3'b111;
                2'b11: read_enables[1:0] = 2'b11, read_enables[3] = 1'b1;
            endcase
        end
    end
    
    // 3x3 窗口輸出組合
    always_comb begin
        case (read_buffer_sel)
            2'b00: window_out = {line_data[2], line_data[1], line_data[0]};
            2'b01: window_out = {line_data[3], line_data[2], line_data[1]};
            2'b10: window_out = {line_data[0], line_data[3], line_data[2]};
            2'b11: window_out = {line_data[1], line_data[0], line_data[3]};
        endcase
    end
    
    assign window_valid_out = process_enable;
    
    // 中斷和最後像素訊號
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            interrupt <= 1'b0;
            last_pixel <= 1'b0;
        end else begin
            interrupt <= (current_state == PROCESSING && read_count == IMAGE_WIDTH-1);
            last_pixel <= interrupt;
        end
    end

endmodule
