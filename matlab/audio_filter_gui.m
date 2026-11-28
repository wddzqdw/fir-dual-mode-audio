function fig = audio_filter_gui(initial_path)
% 音频录制、试听、保存与高低通滤波测试
project_dir = fileparts(fileparts(mfilename('fullpath')));
audio_dir = fullfile(project_dir, 'data', 'audio');
result_dir = fullfile(project_dir, 'evidence', 'audio');
samples = [];
sample_rate = [];
source_path = '';
player = [];
filtered = [];
plot_figures = gobjects(0);
busy = false;

background = [0.95 0.96 0.98];
ink = [0.13 0.20 0.29];
fig = figure('Name', '音频滤波实验台', 'NumberTitle', 'off', ...
    'MenuBar', 'none', 'ToolBar', 'none', 'Color', background, ...
    'Position', [100 100 920 510], 'Resize', 'off', ...
    'CloseRequestFcn', @close_window);
movegui(fig, 'center');

make_text([32 446 850 36], '音频滤波实验台', 21);
make_text([32 412 850 24], '16 阶高低通滤波器  |  采样频率 8000 赫兹  |  设计截止频率 2000 赫兹', 10);
source_label = make_text([32 363 850 27], '请录制语音或选择已有音频', 12);
wave_axes = axes('Parent', fig, 'Units', 'pixels', 'Position', [76 156 800 190]);
xlabel(wave_axes, '时间（秒）');
ylabel(wave_axes, '幅值');
grid(wave_axes, 'on');

record_button = make_button(32, 128, '录音 5 秒', @record_voice);
open_button = make_button(171, 128, '选择音频', @open_audio);
play_button = make_button(310, 100, '试听原音', @play_audio);
low_button = make_button(420, 100, '试听低通', @play_low);
high_button = make_button(530, 100, '试听高通', @play_high);
stop_button = make_button(640, 100, '停止试听', @stop_audio);
save_button = make_button(750, 138, '另存为 WAV', @save_audio);
test_button = make_button(674, 214, '运行高低通测试', @test_audio);
set(test_button, 'Position', [674 22 214 40]);
set(low_button, 'Tag', 'play_low');
set(high_button, 'Tag', 'play_high');
set(test_button, 'Tag', 'run_audio_test', 'BackgroundColor', [0.12 0.32 0.59], ...
    'ForegroundColor', [1 1 1], 'FontWeight', 'bold');
clear_button = make_button(405, 118, '清理本次测试', @clear_test);
set(clear_button, 'Position', [405 22 118 40], 'Tag', 'clear_audio_test');
old_files_button = make_button(532, 132, '删除旧测试文件', @delete_old_files);
set(old_files_button, 'Position', [532 22 132 40]);
status_label = make_text([32 14 355 45], '就绪', 11);
set(status_label, 'Tag', 'audio_status');
update_buttons();

if nargin > 0
    load_audio(initial_path);
end

    function item = make_text(position, label, point_size)
        item = uicontrol(fig, 'Style', 'text', 'Position', position, ...
            'String', label, 'FontSize', point_size, 'FontName', 'Microsoft YaHei', ...
            'HorizontalAlignment', 'left', 'BackgroundColor', background, ...
            'ForegroundColor', ink);
    end

    function item = make_button(left, width, label, callback)
        item = uicontrol(fig, 'Style', 'pushbutton', 'Position', [left 75 width 42], ...
            'String', label, 'FontName', 'Microsoft YaHei', 'FontSize', 11, ...
            'ForegroundColor', ink, 'Callback', callback);
    end

    function update_buttons()
        set([record_button, open_button, old_files_button], 'Enable', enabled(~busy));
        set([play_button, stop_button, save_button, test_button], ...
            'Enable', enabled(~busy && ~isempty(samples)));
        set(clear_button, 'Enable', enabled(~busy && ~isempty(samples)));
        set([low_button, high_button], 'Enable', enabled(~busy && ~isempty(filtered)));
    end

    function value = enabled(condition)
        if condition
            value = 'on';
        else
            value = 'off';
        end
    end

    function begin_work(message)
        busy = true;
        update_buttons();
        set(status_label, 'String', message);
        drawnow;
    end

    function finish_work()
        busy = false;
        update_buttons();
    end

    function show_audio(data, rate, path, label)
        assert(size(data, 1) >= 17, '音频至少需要十七个样本。');
        stop_audio();
        samples = data;
        sample_rate = rate;
        source_path = path;
        clear_results();
        set(source_label, 'String', sprintf('%s   |   %.2f 秒   |   %d 赫兹   |   %d 声道', ...
            label, size(data, 1)/rate, rate, size(data, 2)));
        % 抽取显示点，保留原始样本用于保存和测试
        step = max(1, floor(size(data, 1)/12000));
        indices = 1:step:size(data, 1);
        plot(wave_axes, (indices-1)/rate, data(indices, 1), 'Color', [0.14 0.39 0.71]);
        xlabel(wave_axes, '时间（秒）');
        ylabel(wave_axes, '幅值');
        grid(wave_axes, 'on');
        update_buttons();
    end

    function record_voice(~, ~)
        stop_audio();
        begin_work('正在录音，请对着麦克风说话。');
        release_buttons = onCleanup(@finish_work);
        try
            rate = 44100;
            recorder = audiorecorder(rate, 16, 1);
            recordblocking(recorder, 5);
            show_audio(getaudiodata(recorder), rate, '', '新录音（未保存）');
            set(status_label, 'String', '录音完成。可以试听、保存或直接测试。');
        catch err
            show_error('录音失败', err);
        end
    end

    function open_audio(~, ~)
        [name, directory] = uigetfile({'*.wav', 'WAV 音频 (*.wav)'}, ...
            '选择测试音频', fullfile(audio_dir, '*.wav'));
        if ~isequal(name, 0)
            load_audio(fullfile(directory, name));
        end
    end

    function load_audio(path)
        begin_work('正在读取音频。');
        release_buttons = onCleanup(@finish_work);
        try
            [data, rate] = audioread(path);
            [~, name, extension] = fileparts(path);
            show_audio(data, rate, path, [name extension]);
            set(status_label, 'String', '音频已载入。可以试听或运行测试。');
        catch err
            show_error('读取音频失败', err);
        end
    end

    function play_audio(~, ~)
        play_samples(samples, sample_rate, '正在试听原音。');
    end

    function play_low(~, ~)
        play_samples(filtered.low, filtered.sample_rate, '正在试听低通输出。');
    end

    function play_high(~, ~)
        play_samples(filtered.high, filtered.sample_rate, '正在试听高通输出。');
    end

    function play_samples(data, rate, message)
        stop_audio();
        try
            player = audioplayer(data, rate);
            play(player);
            set(status_label, 'String', message);
        catch err
            show_error('试听失败', err);
        end
    end

    function stop_audio(varargin)
        if ~isempty(player)
            stop(player);
            player = [];
            set(status_label, 'String', '已停止试听。');
        end
    end

    function save_audio(~, ~)
        [name, directory] = uiputfile({'*.wav', 'WAV 音频 (*.wav)'}, ...
            '保存当前音频', fullfile(audio_dir, 'my_voice.wav'));
        if isequal(name, 0)
            return;
        end
        path = fullfile(directory, name);
        try
            audiowrite(path, samples, sample_rate, 'BitsPerSample', 16);
            load_audio(path);
            set(status_label, 'String', ['已保存到 ' path]);
        catch err
            show_error('保存失败', err);
        end
    end

    function test_audio(~, ~)
        stop_audio();
        clear_results();
        begin_work('正在运行 ModelSim 并逐样本比较，完成后将打开两张频谱图。');
        release_buttons = onCleanup(@finish_work);
        try
            path = source_path;
            if isempty(path)
                path = [tempname '.wav'];
                remove_recording = onCleanup(@() delete_if_present(path));
                audiowrite(path, samples, sample_rate, 'BitsPerSample', 16);
            end
            [filtered, plot_figures] = run_audio_filter_demo(path, false);
            % 两路试听共用同一播放增益，保留相对音量并避免削波
            peak = max([1; abs(filtered.low(:)); abs(filtered.high(:))]);
            filtered.low = filtered.low / peak;
            filtered.high = filtered.high / peak;
            set(status_label, 'String', '逐样本比对通过，可以试听低通和高通输出。');
        catch err
            show_error('滤波测试失败', err);
        end
    end

    function clear_results()
        filtered = [];
        delete(plot_figures(isgraphics(plot_figures)));
        plot_figures = gobjects(0);
    end

    function clear_test(~, ~)
        stop_audio();
        clear_results();
        samples = [];
        sample_rate = [];
        source_path = '';
        cla(wave_axes);
        set(source_label, 'String', '请录音或选择已有音频');
        set(status_label, 'String', '已清理本次音频与滤波结果。');
        update_buttons();
    end

    function delete_old_files(~, ~)
        entries = [dir(fullfile(result_dir, '*_low.png')); ...
            dir(fullfile(result_dir, '*_high.png'))];
        names = sort({entries(~[entries.isdir]).name});
        labels = strcat({'图片：'}, names);
        paths = cellfun(@(name) {fullfile(result_dir, name)}, names, 'UniformOutput', false);

        % 列出工程内保存的个人录音，排除随工程提供的演示音频
        demo_names = {'dual_tone_500_3000.wav', 'linear_sweep_200_3600.wav', ...
            'matlab_sample_speech.wav'};
        recordings = dir(fullfile(audio_dir, '*.wav'));
        for entry = recordings(~[recordings.isdir]).'
            if ~any(strcmpi(entry.name, demo_names))
                labels{end+1} = ['录音文件：' entry.name];
                paths{end+1} = {fullfile(audio_dir, entry.name)};
            end
        end

        % 从仿真日志确认临时目录由当前工程生成
        temp_entries = dir(fullfile(tempdir, 'tp*'));
        tb_path = strrep(fullfile(project_dir, 'tb', 'fir_audio_tb.v'), char(92), '/');
        sample_files = {'audio_input.txt', 'audio_low.txt', 'audio_high.txt'};
        for entry = temp_entries([temp_entries.isdir]).'
            directory = fullfile(tempdir, entry.name);
            transcript = fullfile(directory, 'transcript');
            files = fullfile(directory, sample_files);
            if any(isfile(files)) && isfile(transcript) && contains(fileread(transcript), tb_path)
                labels{end+1} = ['仿真样本：' entry.date '  ' entry.name];
                paths{end+1} = files;
            end
        end
        if isempty(paths)
            set(status_label, 'String', '没有可清理的旧测试文件。');
            return;
        end
        [selected, confirmed] = listdlg('ListString', labels, 'InitialValue', [], ...
            'Name', '删除旧测试文件', 'PromptString', '选中要删除的项目，然后点击删除。', ...
            'ListSize', [590 250], 'OKString', '删除', 'CancelString', '取消');
        if ~confirmed
            return;
        end
        removed = 0;
        for index = selected(:).'
            files = paths{index};
            try
                for file_index = 1:numel(files)
                    delete_if_present(files{file_index});
                end
                removed = removed + ~any(isfile(files));
            catch err
                show_error('旧测试文件删除失败', err);
            end
        end
        if ~isempty(source_path) && ~isfile(source_path)
            clear_test([], []);
        end
        set(status_label, 'String', sprintf('已清理 %d 项，未清理 %d 项。', ...
            removed, numel(selected) - removed));
    end

    function delete_if_present(path)
        if isfile(path)
            delete(path);
        end
    end

    function show_error(label, err)
        set(status_label, 'String', label);
        errordlg(err.message, label, 'modal');
    end

    function close_window(~, ~)
        if ~busy
            stop_audio();
            clear_results();
            delete(fig);
        end
    end
end
