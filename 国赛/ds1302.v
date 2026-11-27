module ds1302#(
		parameter write_hour   = 8'h23,
		parameter write_minute = 8'h59,
		parameter write_second = 8'h50
	)(
	input 				clk							,
	input 				rst							,
	output reg [23:0] 		ds1302						,
	output wire      	ds1302_ce                ,//DS1302 复位引脚
	output wire      	ds1302_sclk              ,//DS1302 时钟引脚
	inout  wire      	ds1302_data               //DS1302 双向数据引脚  
	);

	reg power_on;
	reg read_time_req;
	reg reg_power_on;
	wire [7:0] read_second;
	wire [7:0] read_minute;
	wire [7:0] read_hour;
	wire read_time_ack;
	
	//assign reg_power_on = (power_on == 1)? 1 : reg_power_on;initial reg_power_on = 0;
	//assign ds1302 = {read_hour,read_minute,read_second};
	
	//20ms 50_000_000 * 20ms = 1_000_000
	reg [19:0] cnt;
	reg [15:0] counter;
	//cnt
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			{cnt,counter}<=0;
		else if(cnt == 20'd50_000) begin 
			cnt <= cnt;
			counter <= (counter == 20'd10_000) ? 0 : counter + 1;
			end
		else 
			cnt <= cnt + 1;
	end
	//power_on
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			power_on <= 0;
		else if(cnt == 20'd50_000)
			power_on <= 0;
		else if(cnt == 20'd50_000 - 1)
			power_on <= 1;
		else 
			power_on <= power_on;
	end
	//read_time_req
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			read_time_req <= 0;
		else if(counter == 20'd10_000)
			read_time_req <= 1;
		else 
			read_time_req <= 0;
	end
	/*
	//reg_power_on
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			reg_power_on <= 0;
		else if(power_on)
			reg_power_on <= 1;
	end
	*/
	//ds1302
	always@(posedge clk,negedge rst) begin 
		if(!rst) 
			ds1302 <= 0;
		else if(read_time_ack) 
			ds1302 = {read_hour,read_minute,read_second};
	end
	ds1302_wr_drive(
    .ds1302_clk           (clk) ,
    .ds1302_rst           (rst) ,
//用.()
    .write_second         (write_second) ,
    .write_minute         (write_minute) ,
    .write_hour           (write_hour) ,
    .write_time_req       (power_on) ,//完整写操作的     写请求
    .write_time_ack       () ,//完整读操作完成   应答信号
//用.()
    .read_second          (read_second),
    .read_minute          (read_minute),
    .read_hour            (read_hour),
    .read_time_req        (read_time_req) ,//完整读操作的 读请求
    .read_time_ack        (read_time_ack) ,//完整读操作完成 应答信号
//DS.()
    .ds1302_ce            (ds1302_ce) ,//DS1302 复位引脚
    .ds1302_sclk          (ds1302_sclk) ,//DS1302 时钟引脚
    .ds1302_data          (ds1302_data)  //DS1302 双向数据引脚  
);
endmodule