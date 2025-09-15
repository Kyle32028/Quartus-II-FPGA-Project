module project
(
input clk,reset,
input left,right,
input ball_speed_up, ball_speed_down,
input shoot,
output [15:0]enable,
output [15:0]data,
output [7:0] seg1,
output [7:0] score_seg1, score_seg10
);

wire[255:0] matrix;
wire[3:0] index;
wire clk_control_1;
wire clk_control_2;
wire clk_control_3;
wire [15:0] bar_row;
wire [3:0] bar_l_pos, bar_r_pos;
wire [7:0] ball_speed;
wire [3:0] ball_y_pos, ball_x_pos, pre_ball_y_pos, pre_ball_x_pos;
wire [2:0] state;

index_cnt M1(clk, 4'hF, index);
div_clk D1(clk, 8'h1E, clk_control_1);
div_clk D2(clk, ball_speed, clk_control_2);
div_clk_2 D3(clk, 12'h1E0, clk_control_3);
bar_controller M2(clk_control_1, reset, left, right, bar_row, bar_l_pos, bar_r_pos);
ball_controller M3(clk_control_2, reset, bar_l_pos, bar_r_pos, shoot, matrix, state);
display M4(clk, index, matrix, bar_row, enable, data);
speed_control M5(clk, reset, ball_speed_up, ball_speed_down, ball_speed);
seven_segment M6(clk, reset, ball_speed_up, ball_speed_down, seg1);
seven_segment_2 M7(clk_control_3, reset, shoot, state, score_seg1, score_seg10);

endmodule

module speed_control(
input clk, reset, ball_speed_up, ball_speed_down,
output reg [7:0] ball_speed
);

reg buttom1, buttom2;
always@(posedge clk)
begin
	if(reset)
	begin
		ball_speed = 8'h3C;
		buttom1 = 0;
		buttom2 = 0;
	end
	else begin
		if(ball_speed_up && (~buttom1))
		begin
			if(ball_speed > 8'h0F)
				ball_speed = ball_speed >> 1;
				buttom1 = 1;
		end
		else if(ball_speed_down && (~buttom2))
		begin
			if(ball_speed < 8'hF0)
				ball_speed = ball_speed << 1;
				buttom2 = 1;
		end
	end
	
	if((~ball_speed_up) && buttom1) buttom1 = 0;
	if((~ball_speed_down) && buttom2) buttom2 = 0;
end
endmodule

module index_cnt
(input clk,
 input [3:0]max,
 output reg [3:0]count);

always@(posedge clk)
begin
    if(count < max)
        count = count + 4'b1;
    else
        count = 4'b0;
end
endmodule

module div_clk
(input clk,
 input [7:0]max,
 output reg clk_c);
reg [7:0]count;
always@(posedge clk)
begin
    if(count < max)
    begin
        count = count + 8'b1;
        clk_c = 1'b0;
    end
    else
    begin
        count = 0;
        clk_c = 1'b1;
    end
end
endmodule

module div_clk_2
(input clk,
 input [11:0]max,
 output reg clk_c);
reg [11:0]count;
always@(posedge clk)
begin
    if(count < max)
    begin
        count = count + 12'b1;
        clk_c = 1'b0;
    end
    else
    begin
        count = 0;
        clk_c = 1'b1;
    end
end
endmodule

module bar_controller
(
input clk,reset,
input left,right,
output reg [15:0] bar_row,
output reg [3:0] bar_l_pos,
output reg [3:0] bar_r_pos
);

always@(posedge clk)
begin

	if(reset)
	begin
		bar_row = 16'b0000001111000000;
		bar_l_pos = 4'd6;
		bar_r_pos = 4'd9;
	end
	else
	begin
	
		if(left)
		begin
			if(bar_row[0] != 1)
			begin
				bar_row = bar_row >> 1;
				bar_l_pos = bar_l_pos - 4'd1;
				bar_r_pos = bar_r_pos - 4'd1;
			end
		end
		else if(right)
		begin
			if(bar_row[15] != 1)
			begin
				bar_row = bar_row << 1;
				bar_l_pos = bar_l_pos + 4'd1;
				bar_r_pos = bar_r_pos + 4'd1;
			end
		end
		
	end
end
endmodule

module ball_controller
(
input clk,reset,
input [3:0] bar_l_pos,
input [3:0] bar_r_pos,
input shoot,
output reg [255:0] matrix,
output reg [2:0] state
);

parameter S_idle = 3'b000, S_1 = 3'b001, S_2 = 3'b010, S_3 = 3'b011, S_4 = 3'b100, S_lose = 3'b101;
reg [3:0] ball_y_pos;
reg [3:0] ball_x_pos;
reg [3:0] pre_ball_y_pos;
reg [3:0] pre_ball_x_pos;
integer i;

always@(posedge clk)
begin
	if(reset)
	begin
		state <= S_idle;
		matrix = 256'd0;
		ball_x_pos = 4'd7;
		ball_y_pos = 4'd14;
	end
	else 
	begin
		pre_ball_y_pos = ball_y_pos;
		pre_ball_x_pos = ball_x_pos;
		
		case(state)
		S_idle:
			begin
				if(shoot) state = S_1;
				else
				begin
					state = S_idle;
					ball_x_pos = 4'd7;
					ball_y_pos = 4'd14;
					matrix[ball_y_pos * 16 + ball_x_pos] = 1;
					matrix[pre_ball_y_pos * 16 + pre_ball_x_pos] = 0;
				end
			end
		S_1:
			begin
				if(ball_x_pos == 15)
				begin
					if(ball_y_pos == 0) state = S_3;
					else state = S_2;
				end
				else if(ball_y_pos == 0) state = S_4;
				else
				begin
					ball_y_pos = ball_y_pos - 4'd1;
					ball_x_pos = ball_x_pos + 4'd1;
				end
			end
		S_2:
			begin
				if(ball_y_pos == 0)
				begin
					if(ball_x_pos == 0) state = S_4;
					else state = S_3;
				end
				else if(ball_x_pos == 0) state = S_1;
				else
				begin
					ball_y_pos = ball_y_pos - 4'd1;
					ball_x_pos = ball_x_pos - 4'd1;
				end
			end
		S_3:
			begin
				if(ball_y_pos == 14)
				begin
					if(ball_x_pos < bar_l_pos || ball_x_pos > bar_r_pos) state = S_lose;
					else if(ball_x_pos == 0) state = S_1;
					else state = S_2;
				end
				else if(ball_x_pos == 0) state = S_4;
				else
				begin
					ball_y_pos = ball_y_pos + 4'd1;
					ball_x_pos = ball_x_pos - 4'd1;
				end
			end
		S_4:
			begin
				if(ball_y_pos == 14)
				begin
					if(ball_x_pos < bar_l_pos || ball_x_pos > bar_r_pos) state = S_lose;
					else if(ball_x_pos == 15) state = S_3;
					else state = S_1;
				end
				else if(ball_x_pos == 15) state = S_3;
				else
				begin
					ball_y_pos = ball_y_pos + 4'd1;
					ball_x_pos = ball_x_pos + 4'd1;
				end
			end
		S_lose:
			begin
				state = S_lose;
				matrix[15:0]   = 16'b0000000000000000;
				matrix[31:16]  = 16'b0000000000000000;
				matrix[47:32]  = 16'b0000000000000000;
				matrix[63:48]  = 16'b0000000000000000;
				matrix[79:64]  = 16'b0000000000000000;
				matrix[95:80]  = 16'b0111101111001110;
				matrix[111:96] = 16'b0000100110010010;
				matrix[127:112]= 16'b0111100110010010;
				matrix[143:128]= 16'b0000100110010010;
				matrix[159:144]= 16'b0000100110010010;
				matrix[175:160]= 16'b0111101111001110;
				matrix[191:176]= 16'b0000000000000000;
				matrix[207:192]= 16'b0000000000000000;
				matrix[223:208]= 16'b0000000000000000;
				matrix[239:224]= 16'b0000000000000000;
				matrix[255:240]= 16'b0000000000000000;
			end
		endcase
		
		matrix[ball_y_pos * 16 + ball_x_pos] = 1;
		matrix[pre_ball_y_pos * 16 + pre_ball_x_pos] = 0;
	end
end

endmodule

module display
(input clk,
 input [3:0]index,
 input [255:0] matrix,
 input [15:0] bar_row,
 output reg [15:0]enable,
 output reg [15:0]data
);
always@(posedge clk)
begin
	enable = 16'h00;
	enable[index] = 1;

	case(index)
		4'd00: begin
			data = matrix[15:0];				
		end
		4'd01: begin
			data = matrix[31:16];				
		end
		4'd02: begin
			data = matrix[47:32];					
		end
		4'd03: begin
			data = matrix[63:48];				
		end
		4'd04: begin
			data = matrix[79:64];				
		end
		4'd05: begin
			data = matrix[95:80];				
		end
		4'd06: begin
			data = matrix[111:96];			
		end
		4'd07: begin
			data = matrix[127:112];				
		end
		4'd08: begin
			data = matrix[143:128];				
		end
		4'd09: begin
			data = matrix[159:144];				
		end
		4'd10: begin
			data = matrix[175:160];				
		end
		4'd11: begin
			data = matrix[191:176];			
		end
		4'd12: begin
			data = matrix[207:192];				
		end
		4'd13: begin
			data = matrix[223:208];				
		end
		4'd14: begin
			data = matrix[239:224];				
		end
		4'd15: begin
			data = bar_row;
		end	
	endcase
end

endmodule

module seven_segment
(
input clk, reset,
input ball_speed_up, ball_speed_down,
output reg [7:0] seg1
);

reg [3:0] num1;
reg [3:0] count;
reg buttom1, buttom2;

always@(posedge clk)
begin
	
	if(reset) count = 3;
	else
	begin
		
		num1 = count % 4'd10;
		
		case(num1)
		0: seg1 = 8'hC0;
		1: seg1 = 8'hF9;
		2: seg1 = 8'hA4;
		3: seg1 = 8'hB0;
		4: seg1 = 8'h99;
		5: seg1 = 8'h92;
		6: seg1 = 8'h82;
		7: seg1 = 8'hF8;
		8: seg1 = 8'h80;
		9: seg1 = 8'h90;
		endcase
		
		if(reset)
		begin
			count = 0;
			buttom1 = 0;
			buttom2 = 0;
		end
		else begin
			if(ball_speed_up && (~buttom1))
			begin
				if(count < 5)
					count = count + 4'd1;
					buttom1 = 1;
			end
			else if(ball_speed_down && (~buttom2))
			begin
				if(count > 1)
					count = count - 4'd1;
					buttom2 = 1;
			end
		end
		
		if((~ball_speed_up) && buttom1) buttom1 = 0;
		if((~ball_speed_down) && buttom2) buttom2 = 0;
		
	end
	
end

endmodule

module seven_segment_2
(
input clk, reset,
input shoot,
input [2:0] state,
output reg [7:0] seg1, seg10
);

parameter S_idle = 3'b000, S_1 = 3'b001, S_2 = 3'b010, S_3 = 3'b011, S_4 = 3'b100, S_lose = 3'b101;
reg [3:0] num1, num10;
reg [7:0] count;

always@(posedge clk)
begin
	
	if(reset) count = 0;
	else
	begin
		
		num1 = count % 4'd10;
		num10 = count / 10;
		
		case(num1)
		0: seg1 = 8'hC0;
		1: seg1 = 8'hF9;
		2: seg1 = 8'hA4;
		3: seg1 = 8'hB0;
		4: seg1 = 8'h99;
		5: seg1 = 8'h92;
		6: seg1 = 8'h82;
		7: seg1 = 8'hF8;
		8: seg1 = 8'h80;
		9: seg1 = 8'h90;
		endcase
		
		case(num10)
		0: seg10 = 8'hC0;
		1: seg10 = 8'hF9;
		2: seg10 = 8'hA4;
		3: seg10 = 8'hB0;
		4: seg10 = 8'h99;
		5: seg10 = 8'h92;
		6: seg10 = 8'h82;
		7: seg10 = 8'hF8;
		8: seg10 = 8'h80;
		9: seg10 = 8'h90;
		endcase
		
		if(reset)
		begin
			count = 0;
		end
		else begin
	
			case(state)
			S_idle:
				begin
					count = 0;
				end
			S_1:
				begin
					if(count == 99) count = 0;
					else count = count + 1;
				end
			S_2:
				begin
					if(count == 99) count = 0;
					else count = count + 1;
				end
			S_3:
				begin
					if(count == 99) count = 0;
					else count = count + 1;
				end
			S_4:
				begin
					if(count == 99) count = 0;
					else count = count + 1;
				end
			S_lose:
				begin
					count = count;
				end
			endcase
		end
		
	end
	
end

endmodule