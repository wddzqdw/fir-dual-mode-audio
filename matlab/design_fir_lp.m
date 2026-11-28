clear;
clc;
close all;
%参数初始化
Fs = 8000;
N = 16;
Fc = 2000;
%归一化截止频率
Wn = Fc/(Fs/2);
%滤波器核心
b = fir1(N, Wn, 'low', hamming(N + 1));

disp('===== 正式项目：十六阶低通有限脉冲响应滤波器 =====');
disp(['采样频率：', num2str(Fs), ' 赫兹']);
disp(['滤波器阶数：', num2str(N)]);
disp(['截止频率：', num2str(Fc), ' 赫兹']);
disp(['系数数量：', num2str(length(b))]);
disp('低通滤波器的系数（从第 0 项到第 16 项）：');
disp(b.');

[H, f] = freqz(b, 1, 2048, Fs);
magnitude_db = 20 * log10(max(abs(H), 1e-6));
%绘图
figure('Name', '十六阶低通滤波器幅频响应');
plot(f, magnitude_db, 'LineWidth', 1.5);
grid on;
title('十六阶低通滤波器幅频响应');
xlabel('频率（赫兹）');
ylabel('幅度（分贝）');
xlim([0, Fs / 2]);
ylim([-100, 5]);
%低通图片与系数
save(fullfile('..', 'data', 'coeff', 'fir_lp16_coefficients.mat'), ...
    'b', 'Fs', 'N', 'Fc');

saveas(gcf, fullfile('..', 'evidence', 'matlab', ...
    'fir_lp16_frequency_response.png'));