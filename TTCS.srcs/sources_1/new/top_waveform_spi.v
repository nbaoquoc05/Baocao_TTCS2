module top_waveform_spi (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [3:0] sw,
    input  wire [1:0] btn,
    output wire       dac_cs_n,
    output wire       dac_sclk,
    output wire       dac_mosi,
    output wire [3:0] led
);

    wire rst = rst_n;

    reg [1:0]  btn0_sync, btn1_sync;
    reg [4:0]  amp_gain;
    reg [7:0]  duty_cycle;
    reg [31:0] phase_inc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            btn0_sync  <= 2'b00;
            btn1_sync  <= 2'b00;
            amp_gain   <= 5'd16;
            duty_cycle <= 8'd128;
        end else begin
            btn0_sync <= {btn0_sync[0], btn[0]};
            btn1_sync <= {btn1_sync[0], btn[1]};

            if (btn0_sync == 2'b01 && amp_gain < 5'd16)
                amp_gain <= amp_gain + 5'd2;
            if (btn1_sync == 2'b01 && amp_gain > 5'd2)
                amp_gain <= amp_gain - 5'd2;

            case (sw[3:2])
                2'b00:   duty_cycle <= 8'd64;
                2'b01:   duty_cycle <= 8'd128;
                2'b10:   duty_cycle <= 8'd192;
                default: duty_cycle <= 8'd128;
            endcase
        end
    end

    always @(*) begin
        case (sw[3:2])
            2'b00:   phase_inc = 32'd4294967;
            2'b01:   phase_inc = 32'd8589934;
            2'b10:   phase_inc = 32'd17179869;
            default: phase_inc = 32'd34359738;
        endcase
    end

    wire        spi_busy;
    wire        spi_done;
    wire        start_trig;
    wire [11:0] dac_data;

    waveform_gen #(
        .SAMPLE_DIV(1000)
    ) u_wave_gen (
        .clk        (clk),
        .rst        (rst),
        .spi_busy   (spi_busy),
        .wave_sel   (sw[1:0]),
        .phase_inc  (phase_inc),
        .duty_cycle (duty_cycle),
        .amp_gain   (amp_gain),
        .start_trig (start_trig),
        .dac_data   (dac_data)
    );

    spi_master #(
        .CLK_DIV(8)
    ) u_spi (
        .clk        (clk),
        .rst        (rst),
        .start_trig (start_trig),
        .din        (dac_data),
        .sclk       (dac_sclk),
        .mosi       (dac_mosi),
        .cs_n       (dac_cs_n),
        .busy       (spi_busy),
        .done       (spi_done)
    );

    assign led = sw;
endmodule