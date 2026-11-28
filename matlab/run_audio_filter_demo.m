function [audio_result, plot_figures] = run_audio_filter_demo(audio_path, save_plots)
% 读取音频，运行高低通电路仿真，逐样本核对后绘制频谱
project_dir = fileparts(fileparts(mfilename('fullpath')));
if nargin == 0
    audio_path = fullfile(project_dir, 'data', 'audio', 'dual_tone_500_3000.wav');
end
if nargin < 2
    save_plots = true;
end
[signal, original_rate] = audioread(audio_path);
Fs = 8000;
signal = signal(:, 1);
if original_rate ~= Fs
    divisor = gcd(Fs, original_rate);
    signal = resample(signal, Fs/divisor, original_rate/divisor);
end
assert(numel(signal) > 16, '音频至少需要十七个样本。');
input_int = min(32767, max(-32768, round(signal * 2^15)));

% 使用独立目录保存中间文件，避免覆盖原有仿真
temp_root = tempdir;
work_dir = tempname(temp_root);
assert(strcmpi(fileparts(work_dir), fileparts(fullfile(temp_root, 'placeholder'))), '仿真目录不在临时文件夹中。');
[created, message] = mkdir(work_dir);
assert(created, '%s', message);
original_dir = pwd;
remove_work = onCleanup(@() clean_work_dir(original_dir, work_dir));
cd(work_dir);
file = fopen('audio_input.txt', 'w');
assert(file >= 0, '无法写入音频样本。');
fprintf(file, '%d\n', input_int);
fclose(file);

rtl = strrep(fullfile(project_dir, 'rtl', 'fir_dual_mode.v'), '\', '/');
tb = strrep(fullfile(project_dir, 'tb', 'fir_audio_tb.v'), '\', '/');
commands = sprintf(['onerror {quit -code 1}; vlib work; ' ...
    'vlog {%s} {%s}; vsim -onfinish stop -voptargs=+acc work.fir_audio_tb; ' ...
    'run -all; if {[examine -radix unsigned sim:/fir_audio_tb/passed] ne 1} ' ...
    '{quit -code 1}; quit -code 0'], rtl, tb);
[status, log_text] = system(['vsim -c -do "' commands '"']);
assert(status == 0, 'ModelSim 运行失败。\n%s', log_text);

% 采用同一份定点输入计算参考值，并与电路输出逐项核对
low = load(fullfile(project_dir, 'data', 'coeff', 'fir_lp16_fixed_coefficients.mat'), 'coeff_int');
high = load(fullfile(project_dir, 'data', 'coeff', 'fir_hp16_fixed_coefficients.mat'), 'coeff_int');
outputs = {load('audio_low.txt'), load('audio_high.txt')};
coefficients = {low.coeff_int, high.coeff_int};
clear remove_work;
mode_names = {'低通', '高通'};
for k = 1:2
    reference = filter(coefficients{k}, 1, input_int);
    assert(isequal(outputs{k}, reference), '%s输出与参考值不一致。', mode_names{k});
    fprintf('%s模式对照通过，共 %d 个样本。\n', mode_names{k}, numel(reference));
end

% 排除启动段，用统一的窗长、频率坐标和纵轴尺度比较
valid = 17:numel(input_int);
window = hamming(min(1024, numel(valid)));
overlap = floor(numel(window)/2);
[P_in, frequency] = pwelch(input_int(valid)/2^15, window, overlap, 2048, Fs);
spectra = zeros(numel(P_in), 3);
spectra(:, 1) = P_in;
for k = 1:2
    spectra(:, k+1) = pwelch(outputs{k}(valid)/2^30, window, overlap, 2048, Fs);
end
spectra_db = 10*log10(max(spectra, 1e-14));
limits = [min(spectra_db(:))-2, max(spectra_db(:))+2];
[~, audio_name] = fileparts(audio_path);
result_dir = fullfile(project_dir, 'evidence', 'audio');
if save_plots && ~exist(result_dir, 'dir')
    mkdir(result_dir);
end
suffixes = {'low', 'high'};
plot_figures = gobjects(2, 1);
try
    for k = 1:2
        fig = figure('Name', [mode_names{k}, '滤波前后频谱对比'], 'NumberTitle', 'off');
        plot_figures(k) = fig;
        plot(frequency, spectra_db(:, 1), 'b-', frequency, spectra_db(:, k+1), 'r--', 'LineWidth', 1.2);
        grid on;
        xlim([0, Fs/2]);
        ylim(limits);
        xlabel('频率（赫兹）');
        ylabel('功率谱密度（分贝/赫兹）');
        title([mode_names{k}, '滤波前后频谱对比']);
        legend('实际送入电路的音频', '电路输出', 'Location', 'best');
        if save_plots
            print(fig, fullfile(result_dir, [audio_name, '_', suffixes{k}, '.png']), '-dpng', '-r180');
        end
    end
catch err
    delete(plot_figures(isgraphics(plot_figures)));
    rethrow(err);
end
if save_plots
    fprintf('频谱图已保存至 %s\n', result_dir);
end

% 将已通过比对的电路输出还原为试听幅值
if nargout > 0
    audio_result = struct('sample_rate', Fs, 'low', outputs{1}/2^30, ...
        'high', outputs{2}/2^30);
end
end

function clean_work_dir(original_dir, work_dir)
% 先退出仿真目录，再删除本次创建的工作目录及其中的样本文件
cd(original_dir);
if isfolder(work_dir)
    [ok, message] = rmdir(work_dir, 's');
    if ~ok
        warning('无法清理本次仿真目录 %s。%s', work_dir, message);
    end
end
end
