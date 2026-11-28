clear;
clc;

%% 1. 读取两组定点系数和同一份混合输入
project_dir = fileparts(fileparts(mfilename('fullpath')));
data_dir = fullfile(project_dir, 'data');

lp = load(fullfile(data_dir, 'coeff', 'fir_lp16_fixed_coefficients.mat'));
hp = load(fullfile(data_dir, 'coeff', 'fir_hp16_fixed_coefficients.mat'));

assert(lp.Fs == hp.Fs && lp.N == hp.N && lp.scale == hp.scale, ...
    '请检查两种模式的采样频率、滤波器阶数和缩放倍数。');

input_text = fileread(fullfile(data_dir, 'input', 'mixed.hex'));
x_int = sscanf(input_text, '%x');

% 将十六位补码还原成有正负号的整数
negative = x_int >= 2^15;
x_int(negative) = x_int(negative) - 2^16;

% 对相同输入使用两组不同的系数
y_lp_int = filter(lp.coeff_int, 1, x_int);
y_hp_int = filter(hp.coeff_int, 1, x_int);
%% 2. 换回幅值尺度，绘制三组时间波形
Fs = lp.Fs;
n = (0:numel(x_int)-1).';
input_scale = 2^15;

x = x_int / input_scale;
y_lp = y_lp_int / (input_scale * lp.scale);
y_hp = y_hp_int / (input_scale * hp.scale);

shown = lp.N + (1:48);
time_ms = n(shown) * 1000 / Fs;
signals = [x, y_lp, y_hp];
titles = {'原始双频输入', '低通模式参考输出', '高通模式参考输出'};

fig = figure('Name', '双模式滤波对比', 'NumberTitle', 'off');
for k = 1:3
    subplot(3, 1, k);
    plot(time_ms, signals(shown, k), '.-');
    grid on;
    title(titles{k});
    xlabel('采样时刻（毫秒）');
    ylabel('幅值');
    xlim([time_ms(1), time_ms(end)]);
    ylim([-1.05, 1.05]);
end

saveas(fig, fullfile(project_dir, 'evidence', 'matlab', ...
    'fir_dual_mode_comparison.png'));

%% 3. 计算稳态区间内两个频率分量的幅度变化
steady = lp.N + 1:numel(x);
test_frequencies = [500; 3000];
basis = exp(-1i * 2*pi/Fs * (test_frequencies * n(steady).'));

amplitudes = abs(basis * signals(steady, :));
gain_lp_db = 20 * log10(amplitudes(:, 2) ./ amplitudes(:, 1));
gain_hp_db = 20 * log10(amplitudes(:, 3) ./ amplitudes(:, 1));

fprintf('频率（赫兹）  低通幅度变化（分贝）  高通幅度变化（分贝）\n');
for k = 1:numel(test_frequencies)
    fprintf('%10d %20.4f %20.4f\n', ...
        test_frequencies(k), gain_lp_db(k), gain_hp_db(k));
end