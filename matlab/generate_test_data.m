clear;
clc;

% 读取上一阶段保存的定点系数
project_dir = fileparts(fileparts(mfilename('fullpath')));
data_dir = fullfile(project_dir, 'data');
coeff_dir = fullfile(data_dir, 'coeff');
load(fullfile(coeff_dir, 'fir_hp16_fixed_coefficients.mat'), 'coeff_int', 'scale', 'Fs', 'N');

% 双频各取一半幅值，为叠加预留空间
sample_count = 256;
n = 0:sample_count-1;
input_scale = 2^15;
low = 0.5 * sin(2*pi*500*n/Fs);
high = 0.5 * sin(2*pi*3000*n/Fs);
impulse = [0.5, zeros(1, sample_count-1)];
input_samples = round(input_scale * [impulse; low; high; low + high]);
assert(all(input_samples(:) >= -32768 & input_samples(:) <= 32767), '输入样本超出十六位有符号整数范围。');

% 保留完整乘加结果，复位后的历史样本按零处理
acc_bits = 32 + ceil(log2(N + 1));
reference = zeros(size(input_samples));
case_names = {'impulse', 'low', 'high', 'mixed'};
for k = 1:numel(case_names)
    reference(k, :) = filter(coeff_int, 1, input_samples(k, :));
end
assert(all(reference(:) >= -2^(acc_bits-1) & reference(:) < 2^(acc_bits-1)), '参考输出超出累加器范围。');
assert(isequal(reference(1, 1:N+1), input_samples(1, 1) * coeff_int(:).'), '单位脉冲形状测试的系数顺序异常。');

% 每行保存一个数，按相同顺序供仿真逐项读取
write_hex(fullfile(coeff_dir, 'fir_hp16_coeff.hex'), coeff_int, 16);
for k = 1:numel(case_names)
    file_name = [case_names{k}, '.hex'];
    write_hex(fullfile(data_dir, 'input', file_name), input_samples(k, :), 16);
    write_hex(fullfile(data_dir, 'golden', file_name), reference(k, :), acc_bits);
end

% 还原幅值尺度，使用稳态区间计算混合信号中两种频率的幅度比
input_plot = input_samples / input_scale;
output_plot = reference / (input_scale * scale);
steady = N+1:sample_count;
test_frequencies = [500; 3000];
basis = exp(-1i * 2*pi/Fs * (test_frequencies * n(steady)));
input_amp = abs(basis * input_plot(4, steady).');
output_amp = abs(basis * output_plot(4, steady).');
gain_db = 20 * log10(output_amp ./ input_amp);
fprintf('每组样本数：%d，输入位宽：16，参考输出位宽：%d\n', sample_count, acc_bits);
fprintf('混合信号中 500 赫兹的幅度变化：%.4f 分贝\n', gain_db(1));
fprintf('混合信号中 3000 赫兹的幅度变化：%.4f 分贝\n', gain_db(2));

% 用同一幅值范围对比各组稳态波形
shown = N+1:N+48;
time_ms = n(shown) * 1000/Fs;
fig = figure('Name', '高通滤波输入与参考输出', 'NumberTitle', 'off', ...
    'Color', 'w', 'Position', [100 100 940 660]);
plot_titles = {'500 赫兹低频信号', '3000 赫兹高频信号', '双频混合信号'};
for k = 1:3
    subplot(3, 1, k);
    plot(time_ms, input_plot(k+1, shown), 'b.-', ...
        time_ms, output_plot(k+1, shown), 'r.--');
    grid on;
    ylim([-1.05, 1.05]);
    title(plot_titles{k});
    xlabel('采样时刻（毫秒）');
    ylabel('幅值');
    if k == 1
        legend('输入', '定点参考输出', 'Location', 'northeast');
    end
end
saveas(fig, fullfile(project_dir, 'evidence', 'matlab', 'fir_hp16_test_signals.png'));

function write_hex(path, values, bits)
    % 将负数转换为指定位宽的补码，再逐行写入十六进制
    [file_id, message] = fopen(path, 'w');
    assert(file_id >= 0, '无法创建数据文件：%s', message);
    close_file = onCleanup(@() fclose(file_id));
    hex_text = dec2hex(mod(values(:), 2^bits), ceil(bits/4));
    for row = 1:size(hex_text, 1)
        fprintf(file_id, '%s\n', hex_text(row, :));
    end
end
