/*	遇到了一个有意的问题：

UART 发送问题（258行）：最后一个数字发完后，由于tx_en是一直拉高的，在发送下一个数据时，
tx_data没有赋值，预期发送上一个数据的最后一位[235957][1233，实际收到的是 [235957][123P。
这是因为uart_tx模块没有所存数据，恰好uart需要第一位启动发送，而在发送第二位时，状态机已经
跳转到DONE，这时tx_data已经再次赋值为了P。
解决办法：
1-在uart_tx模块发送数据之前，锁存一下数据,在状态跳转之前，就把tx_data赋好值
2-什么都不改，保持原状，在DONE状态里面tx_data <= "]";(没试过)
这里我采用的是1
*/
module uart_string(
	input 			clk				,
	input 			rst				,
		
	input 			en					,	//start flag
	input [7:0] 	data				,	//send data
	input [23:0] 	ds1302			,	//time
	input [1:0] 	mode				,	//4 modes
	input [1:0] 	option			,
	input [1:0] 	ctrl_state		,
	
	output reg 		data_begin		,
	output reg 		token_done		,
	output reg 		data_done		,
	output reg 		uart_done		,
	output 			tx					
	);
	//新版option信号
	//00——data0,data3
	//01——data1
	//10——data2
	//11——done
	//再增加一个begin信号，这个信号辅助center_ctrl模块生成下一个option信号，
	//因为每个字段通过串口开始发送，时间不是一个周期，改变option信号绰绰有余
	/*
	//状态机
	//IDLE
	//1-发送时间戳-【123】
	//2-发送算法标志【a1】
	//3-发送数据【data
	//4-发送间隔符"("【(
	//5-发送间隔符"，"【(data，】
	//6-发送间隔符")"【(data，data)】
	//DONE
	*/
	parameter IDLE 	= 8'b0000_0001,
				 TIME 	= 8'b0000_0010,
				 FLAG 	= 8'b0000_0100,
				 //DATA 	= 8'b0000_1000,
				 DATA0 	= 8'b0000_1000,
				 DATA1 	= 8'b0001_0000,
				 DATA2 	= 8'b0010_0000,
				 DATA3 	= 8'b0000_1111,
				 //TOKEN_L = 8'b0001_0000,
				 TOKEN_D = 8'b0100_0000,
				 //TOKEN_R = 8'b0100_0000,
				 DONE 	= 8'b1000_0000;
	
	reg tx_en;
	//string counter
	reg [3:0] byte_cnt;
	reg [7:0] state;
	reg [7:0] reg_data;
	reg [7:0] tx_data;
	
	wire tx_done;
	wire [1:0] data_width;
	wire [3:0] hund,ten,one;
	assign data_width = 	(reg_data>=100) ? 3 :
								(reg_data>=10 ) ? 2 : 1;
	assign hund = 	reg_data / 100;
	assign ten  = 	(reg_data % 100)/10; 
	assign one  = 	reg_data % 10;
	always@(posedge clk,negedge rst) begin 
		if(!rst) begin 
			state <= IDLE;
			byte_cnt <= 0;
			tx_en <=0;
			tx_data <= 0;
			reg_data <=0;
			
			token_done<=0;
			data_done<=0;
			uart_done<=0;
			data_begin<=0;
		end
		else begin 
			case(state)
			/*=============================
				空闲态-清零，在en信号到来时启动
			*=============================*/
				IDLE:begin
						if(en) begin 
							state <= TIME;
							tx_en <= 1;
							tx_data <= "[";
						end
						else begin
							state <= IDLE;
							tx_en <= 0;
							tx_data <= "*";
							
							token_done<=0;
							data_done<=0;
							uart_done<=0;
							data_begin<=0;
						end
					end
				/*=============================
					时间戳-注意发送h、min、sec
				*=============================*/
				TIME:if(tx_done) begin
						byte_cnt <= byte_cnt + 1;
						case(byte_cnt)
							0: tx_data <= "0" + ds1302[23:20];
							1: tx_data <= "0" + ds1302[19:16];
							2: tx_data <= "0" + ds1302[15:12];
							3: tx_data <= "0" + ds1302[11:8];
							4: tx_data <= "0" + ds1302[7:4];
							5: tx_data <= "0" + ds1302[3:0];
							6: tx_data <= "]";
							7: begin 
							/*=============================
								下一个状态：
									-标志符
									-录入界面
							*=============================*/
									state <= (option == 2'b11) ? DATA1 : FLAG;
									byte_cnt <= 0;
									tx_data <= "[";
									reg_data <= data;
								end
							default : tx_data <= "*";
						endcase
					end
				/*=============================
					标识符-结束后，需要根据option信号选择跳转下一个状态，
					而且，下一个状态只能是“（”或者“data”
				*=============================*/
				FLAG:if(tx_done)begin
					byte_cnt <= byte_cnt + 1;
					case(byte_cnt)
						0: tx_data <= "A";
						1: tx_data <= mode + 1 + "0";
						2: tx_data <= "]";
						3: begin 				
								byte_cnt <= 0;
								tx_data <= "[";
								reg_data <= data;
								
								data_begin <= 1;
								case(mode)
									0:state <= DATA0;
									1:state <= (option == 2'b00) ? DATA0 : DATA1;
									2:state <= DATA1;
									3:state <= DATA2;
								endcase
							end
					endcase
				end
				TOKEN_D:begin 
					data_begin <= 0;
					data_done <= 0;
					if(tx_done) begin
						if(option == 2'b00) begin 
							state <= DATA0;
							tx_data <= ",";
							reg_data <= data;
							data_begin <= 1;
							byte_cnt <= 0;
						end
						else if(option == 2'b01) begin 
							state <= DATA1;
							tx_data <= ",";
							reg_data <= data;
							data_begin <= 1;
							byte_cnt <= 0;
						end
						else if(option == 2'b11) begin 
							//tx_en <= 0;
							state <= DONE;
							tx_data <= "]";
							reg_data <= data;
						end
					end
				end
				//(data,data)
				//由于发送数据位数限制，data0状态的“，”需要token_D来辅助发送，那么，下一个状态的改变，也在token_D来完成
				DATA0:begin 
					
					data_begin <= 0;
					data_done <= 0;
					reg_data <= data;
					
					if(tx_done)begin 
						byte_cnt <= byte_cnt + 1;
						if(byte_cnt == data_width + 1) begin 
							state <= DATA3;
							tx_data <= ",";
							byte_cnt <= 0;
							data_done <= 1;
						end else begin 
							case(byte_cnt)
								0: tx_data <= "(";
								1: tx_data <= 	(data_width == 1) ? "0" + one : 
													(data_width == 2) ? "0" + ten : "0" + hund;
								2: tx_data <= 	(data_width == 2) ? "0" + one : "0" + ten;
								3: tx_data <= "0" + one;
								default : tx_data <= "*";
							endcase
						end
					end
				end
				DATA3:begin
				
					data_done <= 0;
					reg_data <= data;
					
					if(tx_done)begin 
						byte_cnt <= byte_cnt + 1;
						if(byte_cnt == data_width) begin 
							state <= TOKEN_D;
							tx_data <= ")";
							//data_begin <= 1;
							byte_cnt <= 0;
							data_done <= 1;
						end 
						else begin 
							case(byte_cnt)
								0: tx_data <= 	(data_width == 1) ? "0" + one : 
													(data_width == 2) ? "0" + ten : "0" + hund;
								1: tx_data <= 	(data_width == 2) ? "0" + one : "0" + ten;
								2: tx_data <= "0" + one;
								default : tx_data <= "*";
							endcase
						end
					end
				end
				//data,
				DATA1:begin 
				
					data_begin <= 0;
					data_done <= 0;
					reg_data <= data;
					
					if(tx_done)begin 
						byte_cnt <= byte_cnt + 1;
						if(byte_cnt == data_width) begin 
							case(mode)
								1:begin
									//tx_en <= (option == 2'b11) ? 0 : tx_en;
									state <= (option == 2'b11) ? DONE : 
												(option == 2'b00) ? DATA0 : DATA1;
									tx_data <= (option == 2'b11) ? "]": ",";
									data_begin <= 1;
									byte_cnt <= 0;
									data_done <= 1;
								end
								2:begin 
									//tx_en <= (option == 2'b11) ? 0 : tx_en;
									state <= (option == 2'b11) ? DONE : DATA1;
									tx_data <= (option == 2'b11) ? "]": ",";
									data_begin <= 1;
									byte_cnt <= 0;
									data_done <= 1;
								end
								default : begin 
											state <= DONE;
											tx_data <= "]";
											end
							endcase
						end else begin 
							case(byte_cnt)
								0: tx_data <= 	(data_width == 1) ? "0" + one : 
													(data_width == 2) ? "0" + ten : "0" + hund;
								1: tx_data <= 	(data_width == 2) ? "0" + one : "0" + ten;
								2: tx_data <= "0" + one;
								default : tx_data <= "*";
							endcase
						end
					end
				end
				//1.00
				DATA2:begin 
				
					data_begin <= 0;
					data_done <= 0;
					reg_data <= data;
					
					if(tx_done)begin 
						byte_cnt <= byte_cnt + 1;
						if(byte_cnt == 4) begin 
							//tx_en <= (option == 2'b11) ? 0 : tx_en;
							state <= (option == 2'b11) ? DONE : DATA2;
							tx_data <= (option == 2'b11) ? "]": ",";
							data_begin <= 1;
							byte_cnt <= 0;
							data_done <= 1;
						end else begin 
							case(byte_cnt)
								0: tx_data <= "0" + hund;
								1: tx_data <= ".";
								2: tx_data <= "0" + ten;
								3: tx_data <= "0" + one;
								default : tx_data <= "*";
							endcase
						end
					end
				end
				DONE:begin 
					tx_en <= 0;
					//tx_data <= "P";
					data_begin <= 0;
					token_done<= 0;
					data_done <= 0;
					uart_done <= 1;
					byte_cnt <= 0;
					if(tx_done) begin 
						state <= IDLE;
						
					end
				end
			endcase
		end
	end


		uart_tx#(
	.CLK (50_000_000),
	.BPS (115200	)
	)(
	.clk	(clk),
	.rst	(rst),
	.en_tx(tx_en)	,
	.reg_data	(tx_data),
	.tx	(tx)	,
	.done	(tx_done)
	);

endmodule