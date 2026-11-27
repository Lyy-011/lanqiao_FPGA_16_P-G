module center_ctrl(
	input 				clk						,
	input 				rst						,
	input [3:0] 		key_val					,
	input [6:0] 		adc_data					,
	//uart_string
	input 				uart_done				,
	input 				data_begin				,
	input 				data_done				,
	
	output reg [7:0] 	send_data				,
	output reg 			en							,
	output reg [1:0]  state						,
	output reg [1:0] 	mode						,
	output reg [1:0] 	option					,
	//seg
	output reg [7:0] 	show_data				,
	output reg [3:0] 	show_byte				
	);

	parameter 	DATA_IDLE = 2'b00,
					PROCESS	 = 2'b01,
					SEND		 = 2'b10,
					DONE		 = 2'b11;
	//数据存储器 
	reg [7:0] data_mem [15:0];
	reg [3:0] byte_mem [15:0];
	reg [3:0] byte_cnt;
	reg [3:0] send_cnt;
	//算法模块
	
	reg [3:0] process_cnt;
	//算法一：求极值
	reg [7:0] max_data;
	reg [7:0] min_data;
	reg [3:0] max_byte;
	reg [3:0] min_byte;
	//算法二：数据压缩
	reg [3:0] counter;
	reg [3:0] current_cnt;
	//算法三：滑动平均滤波
	reg [8:0] sum;
	//算法四：归一化
	wire [7:0] delta_data;
	reg [1:0] mode_4_cnt; 
	reg [15:0] temp_reg;
	//数据显示-计数器
	reg [3:0] show_cnt;
	//send状态
	reg  data_done_cnt;
	
	assign delta_data = (max_data > min_data) ? max_data - min_data : 0;
	
	//算法切换
	always@(posedge clk,negedge rst) begin 
		if(!rst) mode<=0;
		else if(key_val[1]) 
			mode <= mode + 1;
	end
	
	//状态机
	always@(posedge clk,negedge rst) begin 
		if(!rst) begin 
				state <= DATA_IDLE;
				byte_cnt <= 0;
				process_cnt <= 0;
				max_data <= 0;
				min_data <= 8'hff;
				max_byte <= 0;
				min_byte <= 0;
				counter <= 1;
				current_cnt <= 0;
				sum <= 0;
				en<=0;
				option<=0;
				send_cnt <=0;
				mode_4_cnt <= 0;
				temp_reg<=0;
			end
		else begin 
			case(state)
				DATA_IDLE:begin 
						en<=0;
						option <= 2'b11;
						
						if(key_val[0]) begin 
							data_mem[byte_cnt]<=adc_data;//0 1 2 3 4 
							byte_cnt<=byte_cnt+1;		   //1 2 3 4 5
							//同步进行极值统计
							if(max_data < adc_data) 
								{max_data,max_byte} <= {adc_data,byte_cnt};
							if(min_data > adc_data) 
								{min_data,min_byte} <= {adc_data,byte_cnt};
						end
						else if(key_val[2])
							en<=1;
						else if(key_val[3]) 
							state <= PROCESS;
					end
				PROCESS:begin 
					case(mode)
						0:begin 
							data_mem[1] <= max_data;
							data_mem[0] <= min_data;
							byte_mem[1] <= max_byte;
							byte_mem[0] <= min_byte;
							state <= SEND;
						end
						//算法二 数据压缩
						//process_cnt 计数处理到第几位数据
						//counter		计数同一个数据出现的次数
						//current_cnt	计数结果存储到第几位
						1:begin 
							if(process_cnt == byte_cnt) begin 
									state <= SEND;
								end
							else begin 
								if(data_mem[process_cnt]==data_mem[process_cnt + 1]) begin
										counter <= counter + 1;
										process_cnt <= process_cnt + 1;
									end
							else begin 
									data_mem[current_cnt] <= data_mem[process_cnt];
									byte_mem[current_cnt] <= counter;
									process_cnt <= process_cnt + 1;
									current_cnt <= current_cnt + 1;
									counter <= 1;
								end
							end
						end
						//算法三：滑动滤波
						2:begin 
							if(process_cnt == byte_cnt - 2) begin 
								state <= SEND;
							end
							else begin 
								data_mem[process_cnt] <= (data_mem[process_cnt] + data_mem[process_cnt + 1]  +  data_mem[process_cnt + 2]) / 3;
									process_cnt <= process_cnt + 1;
							end
						end
						//归一化
						3:begin 
							if(process_cnt == byte_cnt) begin 
									state <= SEND;
								end
							else begin 
								mode_4_cnt <= mode_4_cnt + 1;
								case(mode_4_cnt)
									0:temp_reg<=data_mem[process_cnt] - min_data;
									1:temp_reg<=temp_reg* 100;
									2:temp_reg<=temp_reg / delta_data;
									3: begin 
										data_mem[process_cnt] <= temp_reg;
										process_cnt <= process_cnt + 1;
										end
									//default :
								endcase
							end
						end
					endcase
				end
			SEND:begin 
				en <= (send_cnt == 0) ? 1 : 0;
				if(uart_done) begin 
					state <= DONE;
					en<=0;
				end
				else if(data_begin) 
					send_cnt<=send_cnt+1;
					
				case(mode)
					0:begin 
						if(send_cnt == 2)
							option<=2'b11;
						else 
							option <= 2'b00;
						end
					1:begin 
						if(send_cnt == current_cnt)
							option <= 2'b11;
						else if(byte_mem[send_cnt] == 1)
							option <= 2'b01;
						else 
							option <= 2'b00;
						end
					2:begin 
						if(send_cnt == byte_cnt - 2)
							option <= 2'b11;
						else 
							option <= 2'b01;
						end
					3:begin 
						if(send_cnt == byte_cnt)
							option <= 2'b11;
						else 
							option <= 2'b10;
					end
				endcase
			end
			DONE:begin 
						en<=0;
						
						/*
						state <= DATA_IDLE;
				byte_cnt <= 0;
				process_cnt <= 0;
				max_data <= 0;
				min_data <= 8'hff;
				max_byte <= 0;
				min_byte <= 0;
				counter <= 1;
				current_cnt <= 0;
				sum <= 0;
				en<=0;
				option<=0;
				send_cnt <=0;
						*/
					if(key_val[3]) begin 
						state <= DATA_IDLE;
						byte_cnt <= 0;
						process_cnt <= 0;
						max_data <= 0;
						min_data <= 8'hff;
						max_byte <= 0;
						min_byte <= 0;
						counter <= 1;
						current_cnt <= 0;
						sum <= 0;
						option<=0;
						send_cnt<=0;
						mode_4_cnt <=0;
						temp_reg<=0;
					end
				end
			endcase
		end
	end
	//show_byte show_data
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			{show_byte,show_data,show_cnt} <= 0;
		else if(state == DATA_IDLE)begin 
			show_data <= (key_val[0] == 1) ? adc_data : show_data;
			end
		else if(state == DONE) begin 
				show_data <= data_mem[show_cnt];
			case(mode)
				0:begin 
				show_byte <= byte_mem[show_cnt];
					if(key_val[2])
					show_cnt <= (show_cnt == 1)? 0 : show_cnt + 1;
				end
				1:begin
				show_byte <= byte_mem[show_cnt];
					if(key_val[2])
					show_cnt <= (show_cnt == current_cnt - 1)? 0 : show_cnt + 1;
				end
				2:begin 
				show_byte <= show_cnt;
					if(key_val[2])
					show_cnt <= (show_cnt == process_cnt - 1)? 0 : show_cnt + 1;
				end
				3:begin 
				show_byte <= show_cnt;
					if(key_val[2])
					show_cnt <= (show_cnt == process_cnt - 1)? 0 : show_cnt + 1;
				end
			endcase
		end
		else {show_byte,show_data,show_cnt} <= 0;
	end
	//send_data
	wire [15:0] reg_mem;
	
	assign reg_mem = {data_mem[send_cnt-1],4'b000,byte_mem[send_cnt-1]};
	
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			data_done_cnt <= 0;
		else if(data_begin)
			data_done_cnt <= 0;
		else if(data_done)
			data_done_cnt <= data_done_cnt + 1;
	end
	
	always@(posedge clk,negedge rst)begin 
		if(!rst) 
			send_data<=0;
		else if(state == DATA_IDLE)
			send_data <= (key_val[0] == 1) ? adc_data : send_data;
		else begin 
			case(mode)
				0:begin 
					send_data <= (data_done_cnt == 0) ?  data_mem[send_cnt-1] : byte_mem[send_cnt-1];
				end
				1:begin 
					send_data <= 	(byte_mem[send_cnt-1] == 1) ? reg_mem[15:8] : 
										(data_done_cnt == 0) 	  ? reg_mem[15:8] : reg_mem[7:0];
				end
				2: send_data <= data_mem[send_cnt-1];
				3: send_data <= data_mem[send_cnt-1];
			endcase
		end
	end
endmodule