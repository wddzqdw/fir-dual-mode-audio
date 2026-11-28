`timescale 1ns/1ps
module fir_dual_mode (
    input wire clk,
    input wire rst,
    input wire mode,
    input wire signed [15:0] sample_in,
    output reg signed [36:0] sample_out
);
    reg signed [15:0] history [0:15];
    reg signed [36:0] sum;
    integer tap;
    integer delay_index;

    // 系数从 MATLAB 定点系数文件读取并写成硬件常量
    function signed [15:0] coefficient;
        input high_pass;
        input integer index;
        begin
            case (index)
                1: coefficient = high_pass ? 16'sd172 : -16'sd172;
                3: coefficient = high_pass ? -16'sd761 : 16'sd761;
                5: coefficient = high_pass ? 16'sd2494 : -16'sd2494;
                7: coefficient = high_pass ? -16'sd10083 : 16'sd10083;
                8: coefficient = 16'sd16413;
                9: coefficient = high_pass ? -16'sd10083 : 16'sd10083;
                11: coefficient = high_pass ? 16'sd2494 : -16'sd2494;
                13: coefficient = high_pass ? -16'sd761 : 16'sd761;
                15: coefficient = high_pass ? 16'sd172 : -16'sd172;
                default: coefficient = 16'sd0;
            endcase
        end
    endfunction

    // 每次累加使用当前输入与前十六个历史样本
    always @* begin
        sum = sample_in * coefficient(mode, 0);
        for (tap = 1; tap <= 16; tap = tap + 1)
            sum = sum + history[tap-1] * coefficient(mode, tap);
    end

    // 上升沿锁存结果，同时更新历史样本
    always @(posedge clk) begin
        if (rst) begin
            sample_out <= 37'sd0;
            for (delay_index = 0; delay_index < 16; delay_index = delay_index + 1)
                history[delay_index] <= 16'sd0;
        end else begin
            sample_out <= sum;
            history[0] <= sample_in;
            for (delay_index = 1; delay_index < 16; delay_index = delay_index + 1)
                history[delay_index] <= history[delay_index-1];
        end
    end
endmodule
