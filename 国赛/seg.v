module seg(
	input 				clk			,
	input 				rst			,
	input [1:0] 		state			,		
	input [1:0] 		mode			,
	input [7:0] 		adc_data		,
	input [7:0] 		show_data	,
	input [3:0] 		show_byte	,
	input [23:0] 		rtc			,
	
	output reg [7:0] 	seg			,
	output reg [7:0] 	com			
	);

	reg [2:0] byte_cnt;
	reg [3:0] data_buff;
	
	wire [3:0] hun,ten,one;
	
	assign hun = (show_data>=200) ? 2 : 
						(show_data>=100) ? 1 : 0;
	assign ten = (show_data - hun*100) / 10;
	assign one = show_data - hun*100 - ten*10;
	//1000Hz 50_000
	reg [15:0] cnt;
	always@(posedge clk,negedge rst)begin 
		if(!rst) cnt <= 0;
		else if(cnt == 16'd50_000 - 1) 
			cnt <= 0;
		else cnt <= cnt + 1;
	end
	//byte_cnt
	always@(posedge clk,negedge rst)begin 
		if(!rst) byte_cnt<=0;
		else if(cnt == 16'd50_000 - 1)
			byte_cnt<= byte_cnt + 1;
		else byte_cnt<= byte_cnt;
	end
	//data_buff
	always@(posedge clk,negedge rst)begin 
		if(!rst) data_buff<=0;
		else if(state == 0)begin 
		/*
		case(byte_cnt)
				0:data_buff<=rtc[23:20];
				1:data_buff<=rtc[19:16];
				2:data_buff<=rtc[15:12];
				3:data_buff<=rtc[11:8];
				
				4:data_buff<=rtc[7:4];
				5:data_buff<=rtc[3:0];
				6:data_buff<=4'hf;
				7:data_buff<=4'hf;
				default : data_buff<=0;
			endcase
		*/
			case(byte_cnt)
				0:data_buff<=4'hc;
				1:data_buff<=hun;
				2:data_buff<=ten;
				3:data_buff<=one;
				
				4:data_buff<=4'hb;
				5:data_buff<=adc_data/100;
				6:data_buff<=(adc_data/10)%10;
				7:data_buff<=adc_data%10;
				default : data_buff<=0;
			endcase
			
		end
		else begin 
			case(byte_cnt)
				0:data_buff<=4'ha;
				1:data_buff<=mode + 1;
				2:data_buff<=hun;
				3:data_buff<=ten;
				
				4:data_buff<=one;
				5:data_buff<=4'hb;
				6:data_buff<=show_byte/10;
				7:data_buff<=show_byte%10;
				default : data_buff<=0;
			endcase
		end
	end
	//seg
	always@(posedge clk,negedge rst)begin 
		if(!rst) seg <= 8'hff;
		else begin 
			case(data_buff)
			0:seg<=8'hc0;
			1:seg<=8'hf9;
			2:seg<=8'ha4;
			3:seg<=8'hb0;
			
			4:seg<=8'h99;
			5:seg<=8'h92;
			6:seg<=8'h82;
			7:seg<=8'hf8;
			
			8:seg<=8'h80;
			9:seg<=8'h90;
			4'ha:seg<=8'h88;
			4'hb:seg<=8'b1011_1111;//-
			4'hc:seg<=8'hc6;
			default:seg <= 8'hff;
			endcase
			seg[7] <= ((state != 0)&&(mode == 2'b11)&&(byte_cnt == 2)) ? 0 : 1;
		end
	end
	//com
	always@(posedge clk,negedge rst)begin 
		if(!rst) com <= 8'hff;
		else com <= ~(1<<byte_cnt);
	end	
endmodule