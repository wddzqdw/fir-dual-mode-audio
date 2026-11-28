% 生成用于固定参数高低通滤波测试的单声道音频
project_dir = fileparts(fileparts(mfilename('fullpath')));
audio_dir = fullfile(project_dir, 'data', 'audio');
if ~exist(audio_dir, 'dir')
    mkdir(audio_dir);
end

Fs = 8000;

% 等幅双频信号，分别测试通带与阻带的代表频点
t = (0:2*Fs-1).' / Fs;
dual_tone = 0.35 * sin(2*pi*500*t) + 0.35 * sin(2*pi*3000*t);
audiowrite(fullfile(audio_dir, 'dual_tone_500_3000.wav'), dual_tone, Fs, ...
    'BitsPerSample', 16);

% 线性扫频，观察频率经过设计截止频率附近的变化
duration = 3;
t = (0:duration*Fs-1).' / Fs;
f_start = 200;
f_end = 3600;
slope = (f_end - f_start) / duration;
sweep = 0.65 * sin(2*pi*(f_start*t + 0.5*slope*t.^2));
audiowrite(fullfile(audio_dir, 'linear_sweep_200_3600.wav'), sweep, Fs, ...
    'BitsPerSample', 16);

files = dir(fullfile(audio_dir, '*.wav'));
for k = 1:numel(files)
    path = fullfile(audio_dir, files(k).name);
    info = audioinfo(path);
    samples = audioread(path);
    assert(info.SampleRate == Fs && info.NumChannels == 1 && info.BitsPerSample == 16, ...
        '音频格式不符合实验要求。');
    fprintf('%s  %.3f 秒  %d 个样本  峰值 %.4f\n', ...
        files(k).name, info.Duration, info.TotalSamples, max(abs(samples)));
end
