clear;
clc;

%% 1. 读取两组系数和同一条连续输入
project_dir = fileparts(fileparts(mfilename('fullpath')));
data_dir = fullfile(project_dir, 'data');
lp = load(fullfile(data_dir, 'coeff', 'fir_lp16_fixed_coefficients.mat'));
hp = load(fullfile(data_dir, 'coeff', 'fir_hp16_fixed_coefficients.mat'));
assert(lp.Fs == hp.Fs && lp.N == hp.N && lp.scale == hp.scale, ...
    '两种模式的采样频率、阶数和系数缩放倍数必须一致。');

x_int = sscanf(fileread(fullfile(data_dir, 'input', 'mixed.hex')), '%x');
negative = x_int >= 2^15;
x_int(negative) = x_int(negative) - 2^16;
sample_count = numel(x_int);
Fs = lp.Fs;
tap_count = lp.N + 1;

%% 2. 规定每个样本使用哪种模式
% 第一个样本的编号为零，编号一百二十一对应文件的第一百二十二行
switch_n = 121;
assert(switch_n >= lp.N && switch_n < sample_count - 1, ...
    '切换点应位于历史样本填满之后，并留出后续样本。');
n = (0:sample_count-1).';
mode = n >= switch_n;  % 零为低通，一为高通

%% 3. 逐样本更新输入历史，并按当前模式乘加
history = zeros(tap_count, 1);
y_switch_int = zeros(sample_count, 1);
for k = 1:sample_count
    history = [x_int(k); history(1:end-1)];
    if mode(k)
        coeff = hp.coeff_int(:);
    else
        coeff = lp.coeff_int(:);
    end
    y_switch_int(k) = sum(coeff .* history);
end

%% 4. 计算固定模式参考，并逐样本核对
y_lp_int = filter(lp.coeff_int, 1, x_int);
y_hp_int = filter(hp.coeff_int, 1, x_int);
expected = y_lp_int;
expected(mode) = y_hp_int(mode);
difference = y_switch_int - expected;

fprintf('样本编号  模式  切换计算值  参考值  差值\n');
for k = switch_n:switch_n+2
    fprintf('%8d %5d %11.0f %11.0f %5.0f\n', ...
        n(k), mode(k), y_switch_int(k), expected(k), difference(k));
end
assert(all(difference == 0), '切换计算与固定模式参考存在差异。');
fprintf('全部 %d 个样本核对通过，最大绝对差值为 %.0f。\n', ...
    sample_count, max(abs(difference)));

%% 5. 绘制切换点附近的控制信号、输入和输出
input_scale = 2^15;
time_ms = n * 1000 / Fs;
x = x_int / input_scale;
y = y_switch_int / (input_scale * lp.scale);
switch_time = switch_n * 1000 / Fs;
window_ms = [max(0, switch_time-4), min(time_ms(end), switch_time+4)];

fig = figure('Name', '低通切换到高通', 'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [100 100 900 650]);
for panel = 1:3
    subplot(3, 1, panel);
    if panel == 1
        stairs(time_ms, double(mode), 'LineWidth', 1.4);
        set(gca, 'YTick', [0 1], 'YTickLabel', {'低通', '高通'});
        ylim([-0.25 1.25]);
        ylabel('模式');
        title('模式控制信号');
    elseif panel == 2
        plot(time_ms, x, '.-');
        ylabel('幅值');
        title('连续双频输入');
    else
        plot(time_ms, y, '.-');
        ylabel('幅值');
        title('切换模式后的输出');
    end
    xlim(window_ms);
    grid on;
    limits = ylim;
    line([switch_time switch_time], limits, 'Color', [0.8 0.15 0.15], ...
        'LineStyle', '--');
    xlabel('采样时刻（毫秒）');
end

saveas(fig, fullfile(project_dir, 'evidence', 'matlab', ...
    'fir_mode_switch.png'));
