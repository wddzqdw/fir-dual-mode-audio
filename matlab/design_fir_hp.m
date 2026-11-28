clear;
clc;
close all;

% 正式项目参数
Fs = 8000;               % 采样频率，单位：赫兹
N = 16;                  % 滤波器阶数
Fc = 2000;               % 截止频率，单位：赫兹

% 计算归一化截止频率
Wn = Fc / (Fs / 2);

% 设计十六阶汉明窗高通有限脉冲响应滤波器
b = fir1(N, Wn, 'high', hamming(N + 1));

% 显示设计参数和系数
disp('===== 正式项目：十六阶高通有限脉冲响应滤波器 =====');
disp(['采样频率：', num2str(Fs), ' 赫兹']);
disp(['滤波器阶数：', num2str(N)]);
disp(['截止频率：', num2str(Fc), ' 赫兹']);
disp(['系数数量：', num2str(length(b))]);
disp('滤波器系数（从第 0 项到第 16 项）：');
disp(b.');

% 计算频率响应
[H, f] = freqz(b, 1, 2048, Fs);
magnitude_db = 20 * log10(max(abs(H), 1e-6));

% 绘制幅频响应
figure('Name', '十六阶高通滤波器幅频响应');
plot(f, magnitude_db, 'LineWidth', 1.5);
grid on;
title('十六阶高通滤波器幅频响应');
xlabel('频率（赫兹）');
ylabel('幅度（分贝）');
xlim([0, Fs / 2]);
ylim([-100, 5]);

% 保存正式结果
save(fullfile('..', 'data', 'coeff', 'fir_hp16_coefficients.mat'), ...
    'b', 'Fs', 'N', 'Fc');
saveas(gcf, fullfile('..', 'evidence', 'matlab', 'fir_hp16_frequency_response.png'));

disp('系数文件和频率响应图已经保存到正式项目目录。');
