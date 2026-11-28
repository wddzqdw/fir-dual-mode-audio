clear;
clc;

%% 1. 定位项目目录，读取原始低通系数
script_dir = fileparts(mfilename('fullpath'));
project_dir = fileparts(script_dir);
coeff_dir = fullfile(project_dir, 'data', 'coeff');
figure_dir = fullfile(project_dir, 'evidence', 'matlab');

load(fullfile(coeff_dir, 'fir_lp16_coefficients.mat'), 'b', 'Fs', 'N');
assert(numel(b) == N + 1, '系数数量应等于滤波器阶数加一。');

%% 2. 将小数系数转换为定点整数
fraction_bits = 15;
scale = 2^fraction_bits;
coeff_int = round(b * scale);

% 检查取整后的数值能否用十六位有符号整数表示
assert(all(coeff_int(:) >= -32768 & coeff_int(:) <= 32767), ...
    '系数超出十六位有符号整数范围。');

% 将定点整数换回原来的尺度，计算最大系数误差
b_quantized = coeff_int / scale;
max_error = max(abs(b_quantized(:) - b(:)));

fprintf('系数数量：%d\n', numel(coeff_int));
fprintf('整数系数最小值：%d\n', min(coeff_int(:)));
fprintf('整数系数最大值：%d\n', max(coeff_int(:)));
fprintf('最大系数绝对误差：%.8g\n', max_error);

%% 3. 计算量化前后的幅频响应
[H_original, f] = freqz(b, 1, 2048, Fs);
H_quantized = freqz(b_quantized, 1, 2048, Fs);

% 设置计算下限，避免对零取对数
original_db = 20 * log10(max(abs(H_original), 1e-6));
quantized_db = 20 * log10(max(abs(H_quantized), 1e-6));

%% 4. 直接计算两个测试频率处的响应
test_frequencies = [500; 3000];

% 每一行对应一个频率，每一列对应一个样本延时
phase = exp(-1i * 2*pi/Fs * (test_frequencies * (0:N)));
test_original_db = 20 * log10(abs(phase * b(:)));
test_quantized_db = 20 * log10(abs(phase * b_quantized(:)));

fprintf('\n频率（赫兹）  量化前（分贝）  量化后（分贝）\n');
for k = 1:numel(test_frequencies)
    fprintf('%10d %14.4f %14.4f\n', ...
        test_frequencies(k), test_original_db(k), test_quantized_db(k));
end

%% 5. 绘制量化前后的幅频响应
fig = figure('Name', '低通滤波器定点化对比', 'NumberTitle', 'off');

plot(f, original_db, 'b-', f, quantized_db, 'r--', 'LineWidth', 1.4);
grid on;
title('低通滤波器量化前后幅频响应对比');
xlabel('频率（赫兹）');
ylabel('幅度（分贝）');
legend('量化前', '量化后', 'Location', 'southwest');
xlim([0, Fs/2]);
ylim([-100, 5]);

%% 6. 保存低通定点系数和对比图
save(fullfile(coeff_dir, 'fir_lp16_fixed_coefficients.mat'), ...
    'coeff_int', 'b_quantized', 'fraction_bits', 'scale', 'Fs', 'N');

saveas(fig, fullfile(figure_dir, 'fir_lp16_quantization_comparison.png'));
disp('低通定点系数和幅频响应对比图已保存。');