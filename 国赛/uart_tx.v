module uart_tx#(
	parameter CLK = 50_000_000,
	parameter BPS = 115200
	)(
	input 			clk		,
	input 			rst		,
	input 			en_tx		,
	input [7:0] 	reg_data		,
	output reg 		tx			,
	output reg 		done		
	);

	localparam MCNT = CLK / BPS - 1;
	
	reg busy;
	reg [19:0] cnt;
	reg [3:0] byte_cnt;
	reg [7:0] data;
	
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			data <= 8'h00;
		else if((en_tx == 1)&&(byte_cnt == 0))
			data <= reg_data;
	end
	//en_tx	busy
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			busy <= 0;
		else if((byte_cnt == 9)&&(cnt == MCNT))
			busy <= 0;
		else if(en_tx) 
			busy <= 1;
	end
		//cnt
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			cnt <= 0;
		else if(busy) begin 
			if(cnt == MCNT) 
				cnt <= 0;
			else 
				cnt <= cnt + 1;
		end
		else 
			cnt <= 0;
	end
	//byte_cnt
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			byte_cnt <=0;
		else if(busy) begin 
			if(cnt == MCNT) 
				byte_cnt <= (byte_cnt == 9)? 0 : byte_cnt + 1;
		end
	end
	//tx
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			tx <= 1;
		else if(busy) begin 
			case(byte_cnt)
				0:tx<=0;
				1:tx<=data[0];
				2:tx<=data[1];
				3:tx<=data[2];
				4:tx<=data[3];
				5:tx<=data[4];
				6:tx<=data[5];
				7:tx<=data[6];
				8:tx<=data[7];
				9:tx<=1;
				default : tx<=1;
			endcase
		end
	end
	//done
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			done <= 0;
		else if((byte_cnt == 9)&&(cnt == MCNT))
			done <= 1;
		else 
			done <= 0;
	end
endmodule