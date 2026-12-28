`timescale 1ns / 1ps

module tb_spi_master();

    // Khai báo tín hi?u
    reg clk;
    reg rst;
    reg start_trig;
    reg [11:0] din;
    wire sclk;
    wire mosi;
    wire cs_n;
    wire done;

    // Kh?i t?o Module SPI Master (UUT)
    spi_master u_spi (
        .clk(clk),
        .rst(rst),
        .start_trig(start_trig),
        .din(din),
        .sclk(sclk),
        .mosi(mosi),
        .cs_n(cs_n),
        .done(done)
    );

    // T?o xung Clock 100MHz (Chu k? 10ns)
    always #5 clk = ~clk;

    initial begin
        // 1. Kh?i t?o tr?ng thái ban ð?u
        clk = 0;
        rst = 1;
        start_trig = 0;
        din = 12'h000;

        #50;
        rst = 0; // Th? reset
        #20;

        // 2. G?i th? d? li?u m?u th? nh?t: 12'hA5A (4096 m?c)
        din = 12'hA5A;
        start_trig = 1;   // Kích ho?t phát
        #10;
        start_trig = 0;   // Gi? xung trigger trong 1 chu k? clock

        // Ch? ð?n khi truy?n xong (tín hi?u done b?t lên)
        @(posedge done);
        #100;

        // 3. G?i ti?p d? li?u m?u th? hai: 12'hFFF (Giá tr? c?c ð?i)
        din = 12'hFFF;
        start_trig = 1;
        #10;
        start_trig = 0;

        @(posedge done);
        #200;

        // K?t thúc mô ph?ng
        $finish;
    end

endmodule