%% FPGA多算法模块 MATLAB仿真脚本
clear; clc;

% ========== 1. 极值统计模块 ==========
fprintf('========== 1.极值统计模块 ==========\n');
data1 = [8, 26, 42, 58, 79, 41, 53, 34];
[min_val, min_idx, max_val, max_idx] = calc_extreme(data1);
fprintf('原始数据：'); disp(data1);
fprintf('极值结果 MIN=(%d,%d), MAX=(%d,%d)\n\n', min_val, min_idx, max_val, max_idx);

% ========== 2. 无损RLE压缩模块 ==========
fprintf('========== 2.无损压缩模块 ==========\n');
data2 = [34, 34, 40, 40, 60, 72, 72 , 91];
rle_result = rle_compress(data2);
fprintf('原始数据：'); disp(data2);
fprintf('RLE压缩结果：'); disp_rle(rle_result);
fprintf('\n');

% ========== 3. 滑动平均滤波(窗口=3，取整) ==========
fprintf('========== 3.滑动平均滤波(窗口3) ==========\n');
data3 = [90, 111, 59, 75, 108, 81, 94];
win = 3;
filter_out = moving_avg_filter(data3, win);
fprintf('原始数据：'); disp(data3);
fprintf('滑动滤波结果：'); disp(filter_out);
fprintf('\n');

% ========== 4. 最大-最小归一化 [0,1]，保留2位小数 ==========
fprintf('========== 4.最大最小归一化 ==========\n');
data4 = [117, 87, 70, 46, 11];
norm_out = minmax_normalize(data4);
fprintf('原始数据：'); disp(data4);
fprintf('归一化结果：'); disp(norm_out);
fprintf('\n');


%% ----------------子函数定义----------------
% 1.极值统计函数：返回最小值、最小值【从0开始索引】；最大值、最大值【从0开始索引】
function [min_val, min_idx, max_val, max_idx] = calc_extreme(data)
    [min_val, min_idx_1] = min(data);
    [max_val, max_idx_1] = max(data);
    min_idx = min_idx_1 - 1;  % 转0起始索引，和题目一致
    max_idx = max_idx_1 - 1;
end

% 2.RLE游程无损压缩，输出cell数组，(数值,计数)成对，单次不重复直接存数值
function rle_out = rle_compress(data)
    n = length(data);
    if n == 0
        rle_out = {};
        return;
    end
    rle_out = {};
    current = data(1);
    cnt = 1;
    for i = 2:n
        if data(i) == current
            cnt = cnt +1;
        else
            if cnt > 1
                rle_out{end+1} = [current, cnt];
            else
                rle_out{end+1} = current;
            end
            current = data(i);
            cnt = 1;
        end
    end
    % 处理最后一组
    if cnt >1
        rle_out{end+1} = [current, cnt];
    else
        rle_out{end+1} = current;
    end
end

% ==========修复后的RLE打印函数，不再使用extractBefore==========
function disp_rle(rle_cell)
    s = '';
    for i=1:length(rle_cell)
        item = rle_cell{i};
        if length(item)==2
            s = [s, sprintf("(%d,%d),", item(1),item(2))];
        else
            s = [s, sprintf("%d,", item)];
        end
    end
    % 去掉最后一个逗号
    if ~isempty(s)
        s = s(1:end-1);
    end
    disp(s);
end

% 3.滑动平均滤波，窗口固定3，结果取整数
function y = moving_avg_filter(x, win_size)
    N = length(x);
    out_len = N - win_size +1;
    y = zeros(1, out_len);
    for i = 1:out_len
        seg = x(i:i+win_size-1);
        y(i) = round(mean(seg)); % 四舍五入保留整数
    end
end

% 4.最大最小归一化，映射到[0,1]，保留2位小数
function res = minmax_normalize(data)
    d_min = min(data);
    d_max = max(data);
    if d_max == d_min
        res = zeros(size(data));
        return;
    end
    raw = (data - d_min)/(d_max - d_min);
    res = round(raw*100)/100; % 保留小数点后2位
end
