`timescale 1ns / 1ps


module TriplePixelLineBuffer(
    parameter WIDTH = 640,
    parameter DATA_WIDTH = 8
)(
    input  wire                    clk,
    input  wire                    rst_n,
    input  wire [DATA_WIDTH-1:0]   data_in,
    input  wire                    write_en,
    input  wire                    read_en,
    output wire [DATA_WIDTH*3-1:0] data_out  // 輸出3個連續像素
);

    // 內部存儲器和指針
    reg [DATA_WIDTH-1:0] buffer [0:WIDTH-1];
    reg [$clog2(WIDTH)-1:0] write_ptr, read_ptr;
    
    // 寫入控制
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            write_ptr <= '0;
        end else if (write_en) begin
            buffer[write_ptr] <= data_in;
            write_ptr <= (write_ptr == WIDTH-1) ? '0 : write_ptr + 1'b1;
        end
    end
    
    // 讀取控制
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            read_ptr <= '0;
        end else if (read_en) begin
            read_ptr <= (read_ptr == WIDTH-1) ? '0 : read_ptr + 1'b1;
        end
    end
    
    // 輸出3個連續像素（處理邊界情況）
    wire [$clog2(WIDTH)-1:0] ptr1 = (read_ptr == WIDTH-1) ? '0 : read_ptr + 1'b1;
    wire [$clog2(WIDTH)-1:0] ptr2 = (ptr1 == WIDTH-1) ? '0 : ptr1 + 1'b1;
    
    assign data_out = {buffer[read_ptr], buffer[ptr1], buffer[ptr2]};

endmodule