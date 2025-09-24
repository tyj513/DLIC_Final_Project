module CONV(clk, reset, interrupt, ready, M0_addr, M0_R_req, M0_R_data, M1_addr, M1_R_req, M1_W_req, M1_W_data, finish);
input clk;
input reset;
input interrupt;
input ready;

output M0_R_req;
output [31:0] M0_addr;
input [31:0] M0_R_data;

output M1_R_req;
output [3:0] M1_W_req;
output [31:0] M1_addr;
output [31:0] M1_W_data;

output finish;

parameter IDLE         = 4'd0;
parameter LOAD_COMPUTE = 4'd1;
parameter FILTER       = 4'd2;
parameter STORE        = 4'd3;
parameter FINISH       = 4'd4;

reg start;

reg [3:0] current_State;
reg [3:0] next_State;

reg [9:0] row, col;
reg [19:0] pixel_addr;
wire [31:0] offset;

reg [4:0] read_counter;
reg M0_R_req;
reg [31:0] M0_addr;

reg  signed [31:0] idata;
reg  [287:0] idata_buff;
reg  signed [31:0] kernel;
wire signed [63:0] mul_temp;
wire [31:0] mul;
reg  [31:0] convTemp;

reg  [31:0] Gx, Gy;
wire [31:0] Gt;

reg [31:0] filter_output;

reg M1_R_req;
reg [3:0] M1_W_req;
reg [31:0] M1_addr;
reg [31:0] M1_W_data;

reg finish;

always @(posedge clk or posedge reset) 
begin
    if (!reset) begin
        start <= 1'b0;
    end else if (ready) begin
        start <= 1'b1;
    end else begin
        start <= 1'b0;
    end
end

always @(posedge clk or posedge reset)
begin
    if(!reset) current_State <= IDLE;
    else current_State <= next_State;
end

always @(*)
begin
    case (current_State)
        IDLE:
            begin
                if(start == 1'd1) next_State = LOAD_COMPUTE;
                else next_State = IDLE;
            end
        LOAD_COMPUTE:
            begin
                if(read_counter == 5'd23) next_State = FILTER;
                else next_State = LOAD_COMPUTE;
            end
        FILTER:
            begin
                if(read_counter == 5'd24) next_State = STORE;
                else next_State = FILTER;
            end
        STORE:
            begin
                if(col == 10'd157 && row == 10'd157) next_State = FINISH;
                else next_State = LOAD_COMPUTE;
            end
        FINISH:
            begin
                next_State = FINISH;
            end
        default:
            begin
                next_State = IDLE;
            end 
    endcase
end 

always @(posedge clk or posedge reset)
begin
    if (!reset) begin
        read_counter <= 5'd0;
    end else if (read_counter == 5'd24) begin
        read_counter <= 5'd0;
    end else if (current_State == LOAD_COMPUTE || current_State == FILTER) begin
        read_counter <= read_counter + 5'd1;
    end else begin
        read_counter <= read_counter;
    end
end

always @(posedge clk or posedge reset)
begin
    if (!reset) begin
        M0_R_req <= 1'd0;
    end else if (current_State == LOAD_COMPUTE) begin
        M0_R_req <= 1'd1;
    end else begin
        M0_R_req <= 1'd0;
    end
end

assign offset = {22'd0, row} << 1;

//M0_addr
always @(posedge clk or posedge reset)
begin
    if (!reset) begin
        M0_addr <= 32'd0;
    end else if (current_State == LOAD_COMPUTE) begin
        case(read_counter)
        5'd0: M0_addr <= {12'd0, pixel_addr} + offset;
        5'd1: M0_addr <= {12'd0, pixel_addr} + offset + 32'd1;
        5'd2: M0_addr <= {12'd0, pixel_addr} + offset + 32'd2;
        5'd3: M0_addr <= {12'd0, pixel_addr} + offset + 32'd480;
        5'd4: M0_addr <= {12'd0, pixel_addr} + offset + 32'd481;
        5'd5: M0_addr <= {12'd0, pixel_addr} + offset + 32'd482;
        5'd6: M0_addr <= {12'd0, pixel_addr} + offset + 32'd960;
        5'd7: M0_addr <= {12'd0, pixel_addr} + offset + 32'd961;
        5'd8: M0_addr <= {12'd0, pixel_addr} + offset + 32'd962;
        default: M0_addr <= 32'd0;
        endcase
    end
end

always @(posedge clk or posedge reset)
begin
    if (!reset) begin
        idata <= 32'd0;
    end else if (current_State == LOAD_COMPUTE) begin
        if (read_counter < 11) begin
            idata <= M0_R_data;
        end else if (read_counter > 11) begin
            idata <= idata_buff[287:256];
        end else begin
            idata <= idata;
        end
    end
end

always @(posedge clk or posedge reset) begin
    if (!reset) begin
        idata_buff <= 288'd0;              
    end else if (current_State == LOAD_COMPUTE) begin
        if (read_counter > 5'd11) begin
            idata_buff <= idata_buff << 32;          
        end
        else begin
            case (read_counter)
                5'd2  : idata_buff[287:256] <= idata;
                5'd3  : idata_buff[255:224] <= idata;
                5'd4  : idata_buff[223:192] <= idata;
                5'd5  : idata_buff[191:160] <= idata;
                5'd6  : idata_buff[159:128] <= idata;
                5'd7  : idata_buff[127:96 ] <= idata;
                5'd8  : idata_buff[95 :64 ] <= idata;
                5'd9  : idata_buff[63 :32 ] <= idata;
                5'd10 : idata_buff[31 :0  ] <= idata;
                default: idata_buff <= idata_buff ;
            endcase
        end
    end
end


always@(posedge clk or posedge reset)
begin
    if(!reset) begin
        {row,col} <= 20'd0;
        pixel_addr <= 10'd0;
    end
    else if(current_State == STORE) begin
        pixel_addr <= pixel_addr + 10'd1;
        if(col == 10'd157) begin
            col <= 10'd0;
            row <= row + 10'd1;
        end    
        else col <= col + 10'd1;
    end
end

//assign pixel_addr = row * 5'd26 + col;

assign mul_temp = $signed(idata) * $signed(kernel);
assign mul = mul_temp[31:0];

always @(posedge clk or posedge reset)
begin
    if(!reset) convTemp <= 32'd0; 
    else if (current_State == LOAD_COMPUTE) begin
        case (read_counter)
        5'd2 : convTemp <= convTemp + mul;
        5'd3 : convTemp <= convTemp + mul;
        5'd4 : convTemp <= convTemp + mul;
        5'd5 : convTemp <= convTemp + mul;
        5'd6 : convTemp <= convTemp + mul;
        5'd7 : convTemp <= convTemp + mul;
        5'd8 : convTemp <= convTemp + mul;
        5'd9 : convTemp <= convTemp + mul;
        5'd10: convTemp <= convTemp + mul;
        5'd12: convTemp <= 32'd0;
        5'd13: convTemp <= convTemp + mul;
        5'd14: convTemp <= convTemp + mul;
        5'd15: convTemp <= convTemp + mul;
        5'd16: convTemp <= convTemp + mul;
        5'd17: convTemp <= convTemp + mul;
        5'd18: convTemp <= convTemp + mul;
        5'd19: convTemp <= convTemp + mul;
        5'd20: convTemp <= convTemp + mul;
        5'd21: convTemp <= convTemp + mul;
        5'd23: convTemp <= 32'd0;
        endcase
    end 
end

always @(posedge clk or posedge reset)
begin
    if(!reset) Gx <= 32'd0; 
    else if (current_State == LOAD_COMPUTE) begin
        if  (convTemp[31] == 0 && read_counter == 5'd11) begin
            Gx <= convTemp;
        end else if (convTemp[31] == 1 && read_counter == 5'd11) begin
            Gx <= ~convTemp + 32'd1;
        end else begin
            Gx <= Gx;
        end
    end
end
         
always @(posedge clk or posedge reset)
begin
    if(!reset) Gy <= 32'd0; 
    else if (current_State == LOAD_COMPUTE) begin
        if  (convTemp[31] == 0 && read_counter == 5'd22) begin
            Gy <= convTemp;
        end else if (convTemp[31] == 1 && read_counter == 5'd22) begin
            Gy <= ~convTemp + 32'd1;
        end else begin
            Gy <= Gy;
        end
    end
end


always@(*)
begin
    case(read_counter)
    //gx
    5'd2   : kernel = 32'hffffffff;
    5'd3   : kernel = 32'd 0;
    5'd4   : kernel = 32'd 1;
    5'd5   : kernel = 32'hFFFFFFFE;
    5'd6   : kernel = 32'd 0;
    5'd7   : kernel = 32'd 2;
    5'd8   : kernel = 32'hffffffff;
    5'd9   : kernel = 32'd 0;
    5'd10  : kernel = 32'd 1;
    //gy
    5'd13  : kernel = 32'd 1;
    5'd14  : kernel = 32'd 2;
    5'd15  : kernel = 32'd 1;
    5'd16  : kernel = 32'd 0;
    5'd17  : kernel = 32'd 0;
    5'd18  : kernel = 32'd 0;
    5'd19   : kernel = 32'hffffffff;
    5'd20   : kernel = 32'hFFFFFFFE;
    5'd21   : kernel = 32'hffffffff;
    default: kernel = 32'd 1;
    endcase
end

assign Gt = Gx + Gy;

//filter
always @(posedge clk or posedge reset)
begin
    if(!reset) begin
        filter_output <= 32'd0;
    end else if (current_State == FILTER) begin
        if (Gt > 50) begin
            filter_output <= 32'hffffffff;
        end else if (Gt < 50)begin
            filter_output <= 32'd0;
        end else begin
            filter_output <= filter_output;
        end
    end else begin
        filter_output <= filter_output;
    end
end

//store
//M1_addr, M1_R_req, M1_W_req, M1_W_data, finish
always @(posedge clk or posedge reset)
begin
    if(!reset) begin
        M1_R_req <= 1'd0;
        M1_W_req <= 4'd0;
        M1_addr <= 32'd0;
        M1_W_data <= 32'd0;
    end else if (current_State == STORE) begin
        M1_R_req <= 1'b1;
        M1_W_req <= 4'b1111;
        M1_addr <= pixel_addr;
        M1_W_data <= filter_output;
    end else begin
        M1_R_req <= 1'd0;
        M1_W_req <= 4'd0;
        M1_addr <= 32'd0;
        M1_W_data <= 32'd0;
    end
end
//finish
always @(posedge clk or posedge reset)
begin
    if(!reset) begin
        finish <= 1'd0;
    end else if (interrupt == 1) begin
        finish <= 1'b1;
    end else if (current_State == FINISH) begin
        finish <= 1'b1;
    end else begin
        finish <= 1'b0;
    end
end

endmodule
