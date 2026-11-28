`timescale 1ns/1ps
module fir_dual_mode_tb;
    reg clk = 0;
    reg rst = 1;
    reg mode = 0;
    reg signed [15:0] sample_in = 0;
    wire signed [36:0] sample_out;
    reg signed [36:0] expected_sample;
    reg passed = 0;
    reg [15:0] inputs [0:255];
    reg modes [0:255];
    reg signed [36:0] expected [0:255];
    integer sample_number;

    fir_dual_mode dut (
        .clk(clk), .rst(rst), .mode(mode),
        .sample_in(sample_in), .sample_out(sample_out)
    );
    always #5 clk = ~clk;

    initial begin
        $readmemh("../data/input/mixed.hex", inputs);
        $readmemh("../data/input/mode_switch.hex", modes);
        $readmemh("../data/golden/mode_switch.hex", expected);
        for (sample_number = 0; sample_number < 256; sample_number = sample_number + 1) begin
            // 下降沿准备数据，上升沿完成计算，等待寄存器更新后检查
            @(negedge clk);
            rst = 0;
            mode = modes[sample_number];
            sample_in = inputs[sample_number];
            expected_sample = expected[sample_number];
            @(posedge clk);
            #1;
            if ((^{mode, sample_in, expected_sample}) === 1'bx ||
                    sample_out !== expected_sample) begin
                $display("样本 %0d 不一致，实际 %0d，参考 %0d",
                    sample_number, sample_out, expected_sample);
                $finish;
            end
            if (sample_number == 81 || sample_number == 161)
                $display("样本 %0d 切换至模式 %0d，输出 %0d，时刻 %0t",
                    sample_number, mode, sample_out, $time);
        end
        passed = 1;
        $display("全部 256 个样本逐项核对通过。");
        $finish;
    end
endmodule
