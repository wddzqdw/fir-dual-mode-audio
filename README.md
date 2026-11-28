# 十六阶高低通可切换有限脉冲响应滤波器

本工程包含 EDA 综合实验的高通滤波器必选题，以及低通扩展、双向模式切换和音频演示自选内容。MATLAB 用于设计滤波系数、生成定点参考值和绘图。ModelSim 运行同一个 Verilog 滤波电路，可验证连续输入时的模式切换，也可对音频分别进行低通和高通处理。

本项目采用 [MIT 许可证](LICENSE)。

## 1. 选择复现路线

- **第一次运行**。按第 2 节检查软件，然后按第 3 节打开音频界面，使用随工程提供的双频音频。
- **完整复现**。完成第 2 节后，从第 4 节重新生成系数和测试数据，再按第 5 节检查电路波形。音频命令行导出见第 6 节。

[双模式音频滤波演示系统框图](docs/audio-filter-system.png)

## 2. 准备软件和工程

本工程在 Windows 上验证，使用 MATLAB R2018a、信号处理工具箱和 ModelSim SE-64 10.6e。使用预置音频即可验证，录制自己的声音时需要麦克风。

### 2.1 找到项目目录

解压或复制完整的工程文件夹。能同时看到 `README.md`、`matlab`、`rtl`、`tb`、`sim` 和 `data` 时，当前看到的就是项目根目录。本手册以 `D:/projects/fir-dual-mode-audio` 为例。工程在其他位置时，把命令中的这段路径替换为实际路径，保留引号或花括号。

### 2.2 检查 MATLAB 和 ModelSim

打开 MATLAB，在显示 `>>` 的**命令行窗口**中逐行输入以下命令并按回车。复制代码块时从命令本身开始。

```matlab
cd('D:/projects/fir-dual-mode-audio/matlab')
pwd
which audio_filter_gui
ver('signal')
[status, version_text] = system('vsim -version');
disp(status)
disp(version_text)
```

| 检查项 | 成功时看到什么 |
| --- | --- |
| `pwd` | 当前文件夹为本工程的 `matlab` 目录 |
| `which audio_filter_gui` | 显示本工程的 `audio_filter_gui.m` 完整路径 |
| `ver('signal')` | 列出信号处理工具箱 `Signal Processing Toolbox` |
| `system('vsim -version')` | 状态值为 `0`，并显示 ModelSim 版本 |

如果找不到 `vsim`，在 Windows 开始菜单搜索**编辑系统环境变量**，依次打开**环境变量 → 用户变量中的 Path → 编辑 → 新建**，加入包含 `vsim.exe` 的文件夹。本机示例为 `D:\modeltech64_10.6e\win64`。保存后关闭并重开 MATLAB 和 PowerShell，再做版本检查。也可在 MATLAB 命令行执行以下命令为当前会话添加路径，将示例目录替换为实际位置。

```matlab
setenv('PATH', ['D:/modeltech64_10.6e/win64' pathsep getenv('PATH')])
```

## 3. 第一次运行音频演示

在 MATLAB 命令行输入以下命令。它会打开音频界面，并载入随工程提供的 2 秒双频音频。

```matlab
cd('D:/projects/fir-dual-mode-audio/matlab')
audio_filter_gui('../data/audio/dual_tone_500_3000.wav');
```

1. 界面加载后，确认能看到输入音频的时域波形。
2. 点击**运行高低通测试**，等待状态显示比对通过。MATLAB 命令行应显示低通和高通**各通过 16,000 个样本**。
3. 查看两幅功率谱密度对比图。蓝色实线表示实际送入电路的音频，红色虚线表示电路输出。低通图中，500 赫兹处的峰值基本保持，3000 赫兹处的峰值下降。高通图中，3000 赫兹处的峰值基本保持，500 赫兹处的峰值下降。需要生成 PNG 文件时，按第 6 节操作。
4. 分别点击**试听原声**、**试听低通**和**试听高通**。两种滤波音频来自 ModelSim 写出的电路输出。

### 3.1 换成自己的录音或音频

点击**录音 5 秒**并对着麦克风说话，或者点击**选择音频**选取一个 `.wav` 文件。可先试听原音，再运行测试。程序选取第一声道，将信号重采样至 8000 赫兹，并量化为 16 位有符号整数。语音测试可使用自己的 WAV 文件或现场录音。

### 3.2 保存或清理测试数据

- 点击**另存为 WAV**可以保存当前输入音频。需要保留频谱图时，可在图窗中手动保存。界面默认只显示频谱图，运行结束后清理本次仿真的临时文件。
- **清理本次测试**会停止播放，清空当前音频和滤波结果，并关闭本次频谱图。
- **删除旧测试文件**会列出可选的历史项目，其中包括 `data/audio` 中的个人录音、`evidence/audio` 中的历史频谱图，以及能从日志确认属于本工程的旧仿真样本。列表默认无选中项。选中后点击**删除**才会处理所选文件。

## 4. 从系数设计开始复现

在 MATLAB 的**命令行窗口**执行以下命令。每运行一段，就按表格核对结果。重新生成会更新同名系数、测试数据和图像。

第一次仅复制源码时，先确认对应输出目录存在。已有这些目录时直接进入下一步。

```matlab
cd('D:/projects/fir-dual-mode-audio/matlab')
output_dirs = {'../data/coeff', '../data/input', '../data/golden', ...
               '../evidence/matlab', '../evidence/modelsim'};
for k = 1:numel(output_dirs)
    if ~isfolder(output_dirs{k})
        mkdir(output_dirs{k});
    end
end
```

```matlab
design_fir_hp
design_fir_lp
```

```matlab
quantize_fir_hp
quantize_fir_lp
```

```matlab
generate_test_data
compare_fir_modes
```

```matlab
verify_fir_mode_switch
verify_fir_mode_roundtrip
```

| 阶段 | 程序执行的任务 | 成功时看到什么 |
| --- | --- | --- |
| 设计系数 | 用汉明窗分别设计 16 阶高通和低通滤波器 | 两种模式各有 17 项系数，`data/coeff` 生成两个浮点系数文件，`evidence/matlab` 生成两幅幅频响应图 |
| 定点量化 | 将系数转换为含 15 位小数的 16 位有符号整数 | `data/coeff` 生成两个定点系数文件，图中显示量化前后的响应 |
| 生成输入并比较固定模式 | 生成单脉冲、低频、高频和双频输入，计算参考值 | 每组 256 个样本，低通在 3000 赫兹处衰减约 55.64 分贝，高通在 500 赫兹处衰减约 57.34 分贝 |
| 生成切换参考 | 单次切换脚本展示一次低通至高通切换，双向脚本生成低通、高通、低通三个区间 | 两个脚本都应显示 256 个样本核对通过，最大绝对差值为 0。双向脚本还写出输入模式序列和对应参考值 |

双向 ModelSim 测试读取以下三个文件的相同行。文件第一行对应采样编号 0。

| 文件 | 用途 |
| --- | --- |
| [双频输入](data/input/mixed.hex) | 16 位有符号输入样本 |
| [模式序列](data/input/mode_switch.hex) | `0` 代表低通，`1` 代表高通 |
| [参考输出](data/golden/mode_switch.hex) | MATLAB 计算的 37 位有符号参考输出，以 10 位十六进制字符写入 |

音频样例可在 MATLAB 中运行 `generate_audio_test_signals` 重新生成。它会写出双频和扫频音频。随工程提供的音频可以直接使用。

## 5. 用 ModelSim 验证模式切换

### 5.1 批量运行并生成日志

打开 **Windows PowerShell**，输入以下命令。这里应切换至工程的 `sim` 目录。

```powershell
Set-Location 'D:/projects/fir-dual-mode-audio/sim'
vsim -c -l ../evidence/modelsim/fir_dual_mode.log -do "do run_fir_dual_mode.do"
$LASTEXITCODE
```

返回值应为 `0`。日志应显示 256 个样本全部核对通过，仿真结束时间为 **2566 纳秒**。编译成功后，脚本加载 `fir_dual_mode_tb`，向滤波电路逐拍送入输入和模式值，比较输出，并保存日志及波形。输出可在 `evidence/modelsim` 找到。

### 5.2 打开波形并定位切换点

打开 **ModelSim 图形界面**。在下方的**命令窗口（Transcript）**输入命令。如果已经加载其他仿真，先执行 `quit -sim` 结束当前仿真。

将下列路径替换为你的工程位置，在 ModelSim 的命令窗口逐行运行。

```tcl
cd {D:/projects/fir-dual-mode-audio/sim}
do show_fir_wave.do
```

脚本编译并加载测试平台、添加信号，运行后保留 Wave 窗口。点击工具栏的**缩放至全程**查看整体，再使用游标定位两个切换点。查看局部波形时，高低电平用于读控制信号，多位数据用有符号十进制读取。

| 波形信号 | 含义与读法 |
| --- | --- |
| `clk` | 时钟。测试平台在下降沿设置输入和模式，电路在上升沿锁存输出 |
| `rst` | 高电平有效的同步复位，在时钟上升沿清除历史样本和输出 |
| `mode` | 当前选择的系数组，`0` 为低通，`1` 为高通 |
| `sample_number` | 样本编号，从 0 开始 |
| `sample_in` | 当前 16 位输入样本 |
| `sample_out`、`expected_sample` | 电路输出及 MATLAB 参考值。在时钟上升沿更新后比较 |
| `passed` | 所有样本比对完成后变为 `1` |

| 样本编号 | 模式切换 | 模式设置时刻（纳秒） | 输出锁存时刻（纳秒） | 整数输出 |
| ---: | --- | ---: | ---: | ---: |
| 81 | 低通至高通 | 820 | 825 | 381193821 |
| 161 | 高通至低通 | 1620 | 1625 | −206723631 |

测试平台在输出锁存后再等 1 纳秒完成核对，因此日志在 826 和 1626 纳秒打印结果。ModelSim 的 10 纳秒周期是仿真时钟，MATLAB 按 8000 赫兹标记音频采样时间，两侧以样本编号对齐。

## 6. 通过命令行导出音频对比图

在 MATLAB 命令行调用音频测试函数，默认使用双频样例。

```matlab
cd('D:/projects/fir-dual-mode-audio/matlab')
run_audio_filter_demo
```

两路核对通过后绘制低通和高通功率谱密度图，写入 `evidence/audio`。同名结果会被覆盖。指定自己的文件时，把下面的路径替换为实际 WAV 文件路径。

```matlab
run_audio_filter_demo('D:/audio/voice.wav');
```

只想查看图窗时，可将第二个参数设为 `false`。如需在 MATLAB 工作区中取得处理结果，可将返回值赋给变量。

```matlab
audio_result = run_audio_filter_demo('../data/audio/dual_tone_500_3000.wav', false);
```

`audio_result.sample_rate` 为输出采样率，`audio_result.low` 和 `audio_result.high` 分别为两路滤波后的样本。

## 7. 工程结构和关键设计参数

| 目录 | 内容 |
| --- | --- |
| [matlab](matlab/) | 系数设计与量化、参考数据、音频界面和仿真控制 |
| [rtl](rtl/) | Verilog 双模式滤波电路，固化两组系数 |
| [tb](tb/) | 双向切换和音频输入两套测试平台 |
| [sim](sim/) | ModelSim 批量运行及波形显示脚本 |
| [data/coeff](data/coeff/) | 系数文件 |
| [data/input](data/input/) 与 [data/golden](data/golden/) | 输入激励、模式与参考输出 |
| [data/audio](data/audio/) | 音频样例与界面保存的录音 |
| [evidence](evidence/) | MATLAB 图片、ModelSim 日志和波形、音频频谱图 |
| [docs](docs/) | 系统框图及滤波器运算流程图 |

滤波器为 16 阶，每种模式使用 17 项系数。设计采样频率为 8000 赫兹，截止频率设为 2000 赫兹。输入和系数采用 16 位有符号整数，缩放倍数均为 2 的 15 次方。乘加结果为 37 位有符号整数，除以 2 的 30 次方即可恢复归一化幅值标度。

连续模式切换测试复用同一条输入延迟链，切换时保留历史样本。音频演示对同一段输入分别运行低通和高通，每轮独立复位。两套测试均使用 [同一个 Verilog 滤波模块](rtl/fir_dual_mode.v)。修改采样率、截止频率、阶数或定点格式时，应同步检查系数、Verilog 常量、位宽和参考测试数据。当前验证范围为寄存器传输级功能仿真。

## 8. 常见问题

| 现象 | 检查方法 |
| --- | --- |
| MATLAB 找不到脚本，或提示找不到系数文件 | 用 `pwd` 检查当前目录是否为 工程下的 `matlab` 目录，用 `which` 检查脚本位置。系数文件缺失时先按第 4 节运行设计和量化 |
| `fir1`、`freqz`、`resample` 或 `pwelch` 无法运行 | 执行 `ver('signal')`，检查信号处理工具箱是否可用 |
| MATLAB 提示无法运行 ModelSim | 在 MATLAB 里运行 `system('vsim -version')`，先解决路径或许可错误，再重新运行测试 |
| ModelSim 找不到输入文件 | 检查运行目录为 工程下的 `sim` 目录，并按第 4 节生成 `mixed.hex` 和两份 `mode_switch.hex` |
| ModelSim 提示找不到模块 | 按第 5 节用脚本一起编译电路和测试平台，查看 Transcript 中最先出现的编译错误 |
| 运行结束后图窗没有保存图片 | 界面默认只显示结果图。使用图窗保存，或按第 6 节运行命令行导出 |
| 录音失败，或播放无声 | 检查 Windows 的输入、输出设备和麦克风权限。可先载入内置双频音频验证滤波流程 |
| MATLAB 注释或 ModelSim 日志乱码 | 本工程的部分 `.m` 文件和日志采用 GBK。用支持选择编码的编辑器按 GBK 打开，README 使用 UTF-8 |
