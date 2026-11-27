//=================================
//未实现功能：
//1-未录入数据，最近录入数据对应的三位数码管熄灭
//
//==================================================================
/*作者:Lyy

		完成时间			:	2026-11-27					
		版本				:	第一版
		资源占用			:	44%
		是否满足时序要求	:	否，Fmax = 20.99MHz，Slack = -46.640
		
		注:上板现象基本正确，但是尚未完成时序要求，尚未完成仿真验证。
		
		存在缺陷:
				1-按键偶尔抖动过大，按下一次，输入多次
				2-归一化无法完成四舍五入，可以在完成数据运算后，加上5
*/
//==================================================================
module top(
	input 			clk			,
	input 			rst			,
	input [3:0] 	key			,
									
	output [7:0] 	seg			,
	output [7:0] 	com			,
	output [3:0]  	led			,
	output 			tx				,
	output 			scl			,
	inout 			sda			,
	
	output wire      	ds1302_ce                ,//DS1302 复位引脚
	output wire      	ds1302_sclk              ,//DS1302 时钟引脚
	inout  wire      	ds1302_data               //DS1302 双向数据引脚  
	);

	wire [3:0] key_val;
	wire [7:0] adc_data;
	wire [7:0] show_data;
	wire [3:0] show_byte;
	wire [1:0] ctrl_state;
	wire [1:0] mode;
	wire [7:0] get_adc_data;
	wire [23:0] ds1302;
	
	wire data_begin;
	wire data_done;
	wire uart_done;
	wire en;
	wire [1:0] option;
	wire [7:0] send_data;
	
	assign led = ~(1<<mode);
	assign adc_data = get_adc_data >> 1;
	//按键
	key key_0 (
	.clk		(clk),
	.rst		(rst),
	.key		(key[0]),

	.key_val	(key_val[0])
	);
	key key_1 (
	.clk		(clk),
	.rst		(rst),
	.key		(key[1]),

	.key_val	(key_val[1])
	);
	key key_2 (
	.clk		(clk),
	.rst		(rst),
	.key		(key[2]),

	.key_val	(key_val[2])
	);
	key key_3 (
	.clk		(clk),
	.rst		(rst),
	.key		(key[3]),

	.key_val	(key_val[3])
	);
	//数码管显示
	seg seg_init(
	.clk			(clk),
	.rst			(rst),
	.state		(ctrl_state)	,		
	.mode			(mode),
	.adc_data	(adc_data),
	.show_data	(show_data),
	.show_byte	(show_byte),
	.rtc			(ds1302),
	.seg			(seg),
	.com			(com)
	);
	//adc数据采集
	adc(
	.clk		(clk),
	.rst		(rst),

	.adc_data(get_adc_data)	,
	.scl		(scl),
	.sda		(sda)
	);
	//算法模块

	center_ctrl(
	.clk				(clk),
	.rst				(rst),
	.key_val			(key_val),
	.adc_data		(adc_data)	,
	
	.uart_done		(uart_done),
	.data_begin		(data_begin),
	.data_done		(data_done),
	
	.send_data		(send_data),
	.en				(en),
	.mode				(mode),
	.state			(ctrl_state),
	.option			(option),
	.show_data		(show_data),
	.show_byte		(show_byte)
	);
	//ds1302
ds1302#(
		.write_hour  (8'h23),
		.write_minute(8'h59),
		.write_second(8'h50)
	)(
	.clk				(clk)	,
	.rst				(rst)	,
	.ds1302			(ds1302)	,
	.ds1302_ce     (ds1302_ce)    ,//DS1302 复位引脚
	.ds1302_sclk   (ds1302_sclk)    ,//DS1302 时钟引脚
	.ds1302_data   (ds1302_data)     //DS1302 双向数据引脚  
	);

uart_string(
	.clk			(clk),
	.rst			(rst),
	.en			(en),	
	.data			(send_data),
	.ds1302		(ds1302),
	.mode			(mode),
	.option		(option),
	.ctrl_state	(ctrl_state),
	.data_begin	(data_begin),
	.data_done	(data_done),
	.uart_done	(uart_done),
	.tx			(tx)	
	);

endmodule