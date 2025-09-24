module button_debouncer #(
    parameter DEBOUNCE_COUNT = 20'd1000000
)(
    input wire clk,
    input wire rst_n,
    input wire btn_in,
    output reg btn_clean,
    output reg btn_pulse
);

reg [19:0] counter;
reg btn_sync1, btn_sync2;
reg btn_prev;

// 雙級同步器
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        btn_sync1 <= 1'b0;
        btn_sync2 <= 1'b0;
    end else begin
        btn_sync1 <= btn_in;
        btn_sync2 <= btn_sync1;
    end
end

// 去彈跳邏輯
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        counter <= 20'd0;
        btn_clean <= 1'b0;
    end else begin
        if (btn_sync2 == btn_clean) begin
            counter <= 20'd0;
        end else begin
            counter <= counter + 1'b1;
            if (counter >= DEBOUNCE_COUNT) begin
                btn_clean <= btn_sync2;
                counter <= 20'd0;
            end
        end
    end
end

// 產生單脈衝
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        btn_prev <= 1'b0;
        btn_pulse <= 1'b0;
    end else begin
        btn_prev <= btn_clean;
        btn_pulse <= btn_clean & ~btn_prev;
    end
end

endmodule