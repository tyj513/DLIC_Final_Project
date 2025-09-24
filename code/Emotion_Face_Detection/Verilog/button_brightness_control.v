module button_brightness_control #(
    parameter BRIGHTNESS_WIDTH = 8,
    parameter CONTRAST_WIDTH = 8,
    parameter DEBOUNCE_COUNT = 20'd1000000
)(
    input wire clk,
    input wire rst_n,
    input wire btn1,  // 對比度減少
    input wire btn2,  // 對比度增加
    input wire btn3,  // 亮度減少
    input wire btn4,  // 亮度增加
    
    output reg [BRIGHTNESS_WIDTH-1:0] brightness_value,
    output reg [CONTRAST_WIDTH-1:0] contrast_value,
    output wire [3:0] button_status,
    output reg parameter_updated
);

// 按鈕去彈跳
wire btn1_pulse, btn2_pulse, btn3_pulse, btn4_pulse;
wire btn1_clean, btn2_clean, btn3_clean, btn4_clean;

button_debouncer #(.DEBOUNCE_COUNT(DEBOUNCE_COUNT)) deb1 (
    .clk(clk), .rst_n(rst_n), .btn_in(btn1),
    .btn_clean(btn1_clean), .btn_pulse(btn1_pulse)
);

button_debouncer #(.DEBOUNCE_COUNT(DEBOUNCE_COUNT)) deb2 (
    .clk(clk), .rst_n(rst_n), .btn_in(btn2),
    .btn_clean(btn2_clean), .btn_pulse(btn2_pulse)
);

button_debouncer #(.DEBOUNCE_COUNT(DEBOUNCE_COUNT)) deb3 (
    .clk(clk), .rst_n(rst_n), .btn_in(btn3),
    .btn_clean(btn3_clean), .btn_pulse(btn3_pulse)
);

button_debouncer #(.DEBOUNCE_COUNT(DEBOUNCE_COUNT)) deb4 (
    .clk(clk), .rst_n(rst_n), .btn_in(btn4),
    .btn_clean(btn4_clean), .btn_pulse(btn4_pulse)
);

// 參數設定
localparam BRIGHTNESS_STEP = 8'd10;
localparam CONTRAST_STEP = 8'd10;
localparam DEFAULT_BRIGHTNESS = 8'd128;
localparam DEFAULT_CONTRAST = 8'd128;

// 參數控制邏輯
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        brightness_value <= DEFAULT_BRIGHTNESS;
        contrast_value <= DEFAULT_CONTRAST;
        parameter_updated <= 1'b0;
    end else begin
        parameter_updated <= 1'b0;
        
        if (btn1_pulse) begin  // 對比度減少
            contrast_value <= (contrast_value >= CONTRAST_STEP) ? 
                             (contrast_value - CONTRAST_STEP) : 8'd0;
            parameter_updated <= 1'b1;
        end
        else if (btn2_pulse) begin  // 對比度增加
            contrast_value <= (contrast_value <= (8'd255 - CONTRAST_STEP)) ? 
                             (contrast_value + CONTRAST_STEP) : 8'd255;
            parameter_updated <= 1'b1;
        end
        else if (btn3_pulse) begin  // 亮度減少
            brightness_value <= (brightness_value >= BRIGHTNESS_STEP) ? 
                               (brightness_value - BRIGHTNESS_STEP) : 8'd0;
            parameter_updated <= 1'b1;
        end
        else if (btn4_pulse) begin  // 亮度增加
            brightness_value <= (brightness_value <= (8'd255 - BRIGHTNESS_STEP)) ? 
                               (brightness_value + BRIGHTNESS_STEP) : 8'd255;
            parameter_updated <= 1'b1;
        end
    end
end

assign button_status = {btn4_clean, btn3_clean, btn2_clean, btn1_clean};

endmodule