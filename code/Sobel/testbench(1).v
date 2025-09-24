`timescale 1ns/10ps
// -------------------------------------------------------------
// 可自行調整的參數（巨集）
// -------------------------------------------------------------
`define CYCLE      10           // 100 MHz ⇒ 1 個 clock = 10 ns
`define IMG_W      160
`define IMG_H      160
// 8-bit 灰階 BMP：檔頭 54 bytes + 調色盤 1024 bytes
`define BMP_HEAD   1078
// -------------------------------------------------------------
// 測試平台開始
// -------------------------------------------------------------
module tb;

// -------------------------------------------------------------
// 0. 影像尺寸常數（宣告於 module 內，符合 Verilog-2001 規範）
// -------------------------------------------------------------
localparam integer OUT_W = `IMG_W - 2;   // 478
localparam integer OUT_H = `IMG_H - 2;   // 478

//------------------------------------------------------------------
// 1. 產生 clock / reset
//------------------------------------------------------------------
reg clk = 0;
always #(`CYCLE/2) clk = ~clk;

reg reset = 0;
initial begin
    #(`CYCLE*10) reset = 1;   // 釋放 reset
end

reg interrupt = 1;
initial begin
    #(`CYCLE*10) interrupt = 0;   // 釋放 reset
end

reg ready = 0;
initial begin
    @(posedge reset);
    #(`CYCLE*5) ready = 1;    // 只拉高一拍
    @(posedge clk) ready = 0;
end

//------------------------------------------------------------------
// 2. 連接待測模組 (CONV)
//------------------------------------------------------------------
wire        M0_R_req;
wire [31:0] M0_addr;
reg  [31:0] M0_R_data;

wire        M1_R_req;
wire [3:0]  M1_W_req;
wire [31:0] M1_addr;
wire [31:0] M1_W_data;

wire        finish;

CONV dut (
    .clk        (clk),
    .reset      (reset),
    .ready      (ready),
    .M0_R_req   (M0_R_req),
    .M0_addr    (M0_addr),
    .M0_R_data  (M0_R_data),
    .M1_R_req   (M1_R_req),
    .M1_W_req   (M1_W_req),
    .M1_addr    (M1_addr),
    .M1_W_data  (M1_W_data),
    .finish     (finish)
);

//------------------------------------------------------------------
// 3. 圖像緩衝區：src_mem 讀入、dst_mem 寫出
//------------------------------------------------------------------
reg [7:0] src_mem [0:(`IMG_W*`IMG_H)-1];
reg [7:0] dst_mem [0:(OUT_W*OUT_H)-1];   // 478 × 478

//------------------------------------------------------------------
// 4. 初始區：讀取 input.bmp → src_mem
//------------------------------------------------------------------
integer fd_in, fd_out;
integer i, x, y;
integer row_pad;
integer dummy;        // 用來接收被捨棄的位元組

initial begin
    fd_in = $fopen("input.bmp", "rb");
    if (fd_in == 0) begin
        $display("ERROR: cannot open input.bmp");
        $finish;
    end

    // 跳過檔頭 (54 byte) + 調色盤 (1024 byte)
    for (i = 0; i < `BMP_HEAD; i = i + 1)
        dummy = $fgetc(fd_in);

    // 每行 padding (BMP 每列需 4 Bytes 對齊)
    row_pad = (4 - (`IMG_W % 4)) % 4; // 480 % 4 = 0

    // BMP 像素資料自底向上
    for (y = `IMG_H-1; y >= 0; y = y - 1) begin
        for (x = 0; x < `IMG_W; x = x + 1)
            src_mem[y*`IMG_W + x] = $fgetc(fd_in);
        // 丟棄對齊填充 bytes
        for (i = 0; i < row_pad; i = i + 1)
            dummy = $fgetc(fd_in);
    end
    $fclose(fd_in);
    $display("Read input.bmp → src_mem  完成");
end

//------------------------------------------------------------------
// 5. 32-bit 讀：將 8-bit 像素打包在 [7:0]
//------------------------------------------------------------------
function [31:0] pack_pixel;
    input [7:0] p;
    pack_pixel = {24'd0, p};
endfunction

always @(negedge clk)
    if (M0_R_req)
        M0_R_data <= pack_pixel(src_mem[M0_addr]);

//------------------------------------------------------------------
// 6. 擷取寫回資料：將最低 8 bits 存入 dst_mem
//------------------------------------------------------------------
function [7:0] unpack_pixel;
    input [31:0] dword;
    unpack_pixel = dword[7:0];
endfunction

always @(posedge clk)
    if (M1_W_req != 4'd0)
        dst_mem[M1_addr] <= unpack_pixel(M1_W_data);

//------------------------------------------------------------------
// 7. 模擬結束：偵測 finish → 輸出 output.bmp
//------------------------------------------------------------------
initial begin
    @(posedge finish);
    $display("CONV finish ↑，開始輸出 output.bmp");

    fd_out = $fopen("output.bmp", "wb");
    if (fd_out == 0) begin
        $display("ERROR: cannot create output.bmp");
        $finish;
    end

    // (a) 直接複製原 BMP header
    fd_in = $fopen("input.bmp", "rb");
    for (i = 0; i < `BMP_HEAD; i = i + 1) begin
        dummy = $fgetc(fd_in);
        $fwrite(fd_out, "%c", dummy);
    end
    $fclose(fd_in);

    // (b) 寫像素資料 (bottom-up + 外圈補 0)
    row_pad = (4 - (`IMG_W % 4)) % 4; // 0

    for (y = `IMG_H-1; y >= 0; y = y - 1) begin
        for (x = 0; x < `IMG_W; x = x + 1) begin
            if (x == 0 || x == `IMG_W-1 || y == 0 || y == `IMG_H-1)
                // 邊框 → 0
                $fwrite(fd_out, "%c", 8'h00);
            else
                // 取自 dst_mem，位移一圈
                $fwrite(fd_out, "%c",
                        dst_mem[(y-1)*OUT_W + (x-1)]);
        end
        // 行尾 padding (本例為 0)
        for (i = 0; i < row_pad; i = i + 1)
            $fwrite(fd_out, "%c", 8'h00);
    end
    $fclose(fd_out);
    $display("► 已產生 480×480 的 output.bmp (外框全黑)");
    #(`CYCLE*20) $finish;
end

endmodule
