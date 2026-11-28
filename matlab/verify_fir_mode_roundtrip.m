clear;
clc;

%% 1. 读取定点系数和连续双频输入
root = fileparts(fileparts(mfilename('fullpath')));
data = fullfile(root, 'data');
lp = load(fullfile(data, 'coeff', 'fir_lp16_fixed_coefficients.mat'));
hp = load(fullfile(data, 'coeff', 'fir_hp16_fixed_coefficients.mat'));
assert(lp.Fs == hp.Fs && lp.N == hp.N && lp.scale == hp.scale, ...
    '两种模式的设计参数必须一致。');
x = sscanf(fileread(fullfile(data, 'input', 'mixed.hex')), '%x');
x(x >= 2^15) = x(x >= 2^15) - 2^16;
n = (0:numel(x)-1).';

%% 2. 设定低通、高通、低通三个区间
first_switch = 81;
second_switch = 161;
assert(numel(x) > second_switch + 1, '输入样本不足。');
mode = n >= first_switch & n < second_switch;

%% 3. 对每个样本选择系数并计算完整乘加结果
coeff = [lp.coeff_int(:), hp.coeff_int(:)];
history = zeros(lp.N + 1, 1);
y = zeros(size(x));
for k = 1:numel(x)
    history = [x(k); history(1:end-1)];
    y(k) = sum(coeff(:, 1 + mode(k)) .* history);
end

%% 4. 用两条固定模式输出逐样本验证
reference = filter(lp.coeff_int, 1, x);
high_reference = filter(hp.coeff_int, 1, x);
reference(mode) = high_reference(mode);
assert(isequal(y, reference), '双向切换结果与参考输出不一致。');
fprintf('全部 %d 个样本核对通过，最大绝对差值为 %.0f。\n', ...
    numel(x), max(abs(y - reference)));
fprintf('样本编号  模式  整数输出\n');
rows = [first_switch + (0:2), second_switch + (0:2)];
fprintf('%8d %5d %11.0f\n', [n(rows), double(mode(rows)), y(rows)].');

%% 5. 导出模式和参考输出，逐行对应原始输入
assert(all(y >= -2^36 & y < 2^36), '参考输出超出三十七位范围。');
write_lines(fullfile(data, 'input', 'mode_switch.hex'), dec2hex(double(mode), 1));
write_lines(fullfile(data, 'golden', 'mode_switch.hex'), dec2hex(mod(y, 2^37), 10));

%% 6. 绘制模式和切换输出
time_ms = n * 1000 / lp.Fs;
fig = figure('Name', '高通与低通双向切换', 'NumberTitle', 'off');
subplot(2, 1, 1);
stairs(time_ms, double(mode), 'LineWidth', 1.4);
set(gca, 'YTick', [0 1], 'YTickLabel', {'低通', '高通'});
ylim([-0.25 1.25]);
xlim([time_ms(1), time_ms(end)]);
grid on;
title('模式控制信号');
ylabel('模式');
xlabel('采样时刻（毫秒）');

subplot(2, 1, 2);
plot(time_ms, y / (2^15 * lp.scale), '.-');
xlim([time_ms(1), time_ms(end)]);
grid on;
title('连续双频输入的滤波输出');
ylabel('幅值');
xlabel('采样时刻（毫秒）');
saveas(fig, fullfile(root, 'evidence', 'matlab', 'fir_mode_roundtrip.png'));

function write_lines(path, words)
    file = fopen(path, 'w');
    assert(file >= 0, '无法创建数据文件：%s', path);
    cleanup = onCleanup(@() fclose(file));
    for row = 1:size(words, 1)
        fprintf(file, '%s\n', words(row, :));
    end
end
