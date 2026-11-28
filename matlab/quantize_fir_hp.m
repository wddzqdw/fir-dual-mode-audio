clear;
clc;

% 从脚本所在位置找到正式项目的系数和图像目录
project_dir = fileparts(fileparts(mfilename('fullpath')));
coeff_dir = fullfile(project_dir, 'data', 'coeff');
figure_dir = fullfile(project_dir, 'evidence', 'matlab');
load(fullfile(coeff_dir, 'fir_hp16_coefficients.mat'), 'b', 'Fs', 'N');

% 放大后取整，再除以同一倍数得到定点系数实际代表的值
fraction_bits = 15;
scale = 2^fraction_bits;
coeff_int = round(b * scale);
assert(all(coeff_int >= -32768 & coeff_int <= 32767), '系数超出十六位有符号整数范围。');
b_quantized = coeff_int / scale;
max_error = max(abs(b_quantized - b));

% 使用同一频率网格计算两组系数的幅频响应
[H_original, f] = freqz(b, 1, 2048, Fs);
H_quantized = freqz(b_quantized, 1, 2048, Fs);
original_db = 20 * log10(max(abs(H_original), 1e-6));
quantized_db = 20 * log10(max(abs(H_quantized), 1e-6));

% 单独计算两个测试频率的响应，避免从图上估读
test_frequencies = [500; 3000];
phase = exp(-1i * 2*pi/Fs * (test_frequencies * (0:N)));
test_original_db = 20 * log10(abs(phase * b(:)));
test_quantized_db = 20 * log10(abs(phase * b_quantized(:)));

fprintf('整数系数（按第零项至第十六项排列）\n');
disp(coeff_int);
fprintf('最大系数绝对误差：%.8g\n', max_error);
fprintf('频率（赫兹）  量化前（分贝）  量化后（分贝）\n');
for k = 1:numel(test_frequencies)
    fprintf('%10d %14.4f %14.4f\n', ...
        test_frequencies(k), test_original_db(k), test_quantized_db(k));
end

% 保存整数系数和幅频响应对比图
save(fullfile(coeff_dir, 'fir_hp16_fixed_coefficients.mat'), ...
    'coeff_int', 'b_quantized', 'fraction_bits', 'scale', 'Fs', 'N');
fig = figure('Name', '高通滤波器定点化对比', 'NumberTitle', 'off');
plot(f, original_db, 'b-', f, quantized_db, 'r--', 'LineWidth', 1.4);
grid on;
title('高通滤波器量化前后幅频响应对比');
xlabel('频率（赫兹）');
ylabel('幅度（分贝）');
legend('量化前', '量化后', 'Location', 'southeast');
xlim([0, Fs/2]);
ylim([-100, 5]);
saveas(fig, fullfile(figure_dir, 'fir_hp16_quantization_comparison.png'));
