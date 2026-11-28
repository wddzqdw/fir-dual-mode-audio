`timescale 1ns/1ps
module fir_audio_tb;
    reg clk = 0, rst = 1, mode = 0;
    reg signed [15:0] sample_in = 0;
    wire signed [36:0] sample_out;
    reg passed = 0;
    integer input_file, output_file, sample_value, result, count, pass_index;

    fir_dual_mode dut(clk, rst, mode, sample_in, sample_out);
    always #5 clk = ~clk;

    initial begin
        // 每种模式独立复位，然后从头读取同一份样本
        for (pass_index = 0; pass_index < 2; pass_index = pass_index + 1) begin
            @(negedge clk);
            rst = 1;
            mode = (pass_index == 1);
            input_file = $fopen("audio_input.txt", "r");
            if (mode)
                output_file = $fopen("audio_high.txt", "w");
            else
                output_file = $fopen("audio_low.txt", "w");
            if (input_file == 0 || output_file == 0) $finish;

            count = 0;
            result = $fscanf(input_file, "%d", sample_value);
            while (result == 1) begin
                if (sample_value < -32768 || sample_value > 32767) $finish;
                @(negedge clk);
                rst = 0;
                sample_in = sample_value;
                @(posedge clk);
                #1;
                if ((^sample_out) === 1'bx) $finish;
                $fdisplay(output_file, "%0d", sample_out);
                count = count + 1;
                result = $fscanf(input_file, "%d", sample_value);
            end
            if (!$feof(input_file) || count == 0) $finish;
            $fclose(input_file);
            $fclose(output_file);
        end
        passed = 1;
        $finish;
    end
endmodule
