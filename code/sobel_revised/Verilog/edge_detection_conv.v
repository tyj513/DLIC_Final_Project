`timescale 1ns / 1ps
 
module edge_detection_conv(
    input  wire        clk,
    input  wire [71:0] pixel_data_in,    // 9個像素 (8位元 x 9)
    input  wire        pixel_valid_in,
    output reg  [7:0]  edge_data_out,
    output reg         edge_valid_out
);

    // Sobel 邊緣檢測核心
    localparam signed [7:0] SOBEL_X [0:8] = '{
        8'sd1,  8'sd0, -8'sd1,
        8'sd2,  8'sd0, -8'sd2,
        8'sd1,  8'sd0, -8'sd1
    };
    
    localparam signed [7:0] SOBEL_Y [0:8] = '{
        8'sd1,  8'sd2,  8'sd1,
        8'sd0,  8'sd0,  8'sd0,
       -8'sd1, -8'sd2, -8'sd1
    };
    
    localparam THRESHOLD = 5000;
    
    // 內部訊號
    reg signed [10:0] mult_x [0:8];
    reg signed [10:0] mult_y [0:8];
    reg               mult_valid;
    
    reg signed [13:0] sum_x, sum_y;
    reg               sum_valid;
    
    reg signed [27:0] gradient_x_sq, gradient_y_sq;
    reg               gradient_valid;
    
    wire signed [28:0] gradient_magnitude;
    
    // 第一級流水線：乘法運算
    always_ff @(posedge clk) begin
        for (int i = 0; i < 9; i++) begin
            mult_x[i] <= SOBEL_X[i] * $signed({1'b0, pixel_data_in[i*8 +: 8]});
            mult_y[i] <= SOBEL_Y[i] * $signed({1'b0, pixel_data_in[i*8 +: 8]});
        end
        mult_valid <= pixel_valid_in;
    end
    
    // 第二級流水線：求和運算
    always_ff @(posedge clk) begin
        sum_x <= mult_x[0] + mult_x[1] + mult_x[2] + mult_x[3] + mult_x[4] + 
                 mult_x[5] + mult_x[6] + mult_x[7] + mult_x[8];
        sum_y <= mult_y[0] + mult_y[1] + mult_y[2] + mult_y[3] + mult_y[4] + 
                 mult_y[5] + mult_y[6] + mult_y[7] + mult_y[8];
        sum_valid <= mult_valid;
    end
    
    // 第三級流水線：平方運算
    always_ff @(posedge clk) begin
        gradient_x_sq <= sum_x * sum_x;
        gradient_y_sq <= sum_y * sum_y;
        gradient_valid <= sum_valid;
    end
    
    // 梯度大小計算
    assign gradient_magnitude = gradient_x_sq + gradient_y_sq;
    
    // 第四級流水線：閾值判斷和輸出
    always_ff @(posedge clk) begin
        edge_data_out <= (gradient_magnitude > THRESHOLD) ? 8'hFF : 8'h00;
        edge_valid_out <= gradient_valid;
    end

endmodule