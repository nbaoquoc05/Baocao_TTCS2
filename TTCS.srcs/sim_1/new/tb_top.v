`timescale 1ns/1ps

module tb_top_waveform_spi;
    reg        clk;
    reg        rst_n;
    reg  [3:0] sw;
    reg  [1:0] btn;
    wire       dac_cs_n;
    wire       dac_sclk;
    wire       dac_mosi;
    wire [3:0] led;

    top_waveform_spi dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .sw       (sw),
        .btn      (btn),
        .dac_cs_n (dac_cs_n),
        .dac_sclk (dac_sclk),
        .dac_mosi (dac_mosi),
        .led      (led)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    reg [15:0] spi_rx_word;
    reg [11:0] dac_analog_val;
    integer    bit_idx;

    always @(negedge dac_cs_n) begin
        spi_rx_word = 16'd0;
        for (bit_idx = 15; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            @(posedge dac_sclk);
            spi_rx_word[bit_idx] = dac_mosi;
        end
        if (spi_rx_word[15:12] == 4'b0011) begin
            dac_analog_val = spi_rx_word[11:0];
        end
    end

initial begin
        rst_n = 1'b1;
        sw    = 4'b0000;
        btn   = 2'b00;

        #100;
        rst_n = 1'b0;

        #2000000;
        sw = 4'b0101;
        #2000000;
        sw = 4'b1010;
        #2000000;

        btn[1] = 1'b1; #200; btn[1] = 1'b0;
        #1000000;
        btn[0] = 1'b1; #200; btn[0] = 1'b0;
        #1000000;

        $finish;
    end
endmodule