module waveform_gen #(
    parameter integer SAMPLE_DIV = 1000
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        spi_busy,
    input  wire [1:0]  wave_sel,
    input  wire [31:0] phase_inc,
    input  wire [7:0]  duty_cycle,
    input  wire [4:0]  amp_gain,
    output reg         start_trig,
    output reg  [11:0] dac_data
);

    reg [31:0] sample_cnt;
    reg        sample_tick;
    reg [31:0] phase_acc;

    reg [11:0] sin_lut [0:63];
    initial begin
        sin_lut[0]  = 12'd2048; sin_lut[1]  = 12'd2248; sin_lut[2]  = 12'd2447; sin_lut[3]  = 12'd2642;
        sin_lut[4]  = 12'd2831; sin_lut[5]  = 12'd3013; sin_lut[6]  = 12'd3185; sin_lut[7]  = 12'd3346;
        sin_lut[8]  = 12'd3495; sin_lut[9]  = 12'd3630; sin_lut[10] = 12'd3750; sin_lut[11] = 12'd3853;
        sin_lut[12] = 12'd3939; sin_lut[13] = 12'd4007; sin_lut[14] = 12'd4056; sin_lut[15] = 12'd4085;
        sin_lut[16] = 12'd4095; sin_lut[17] = 12'd4085; sin_lut[18] = 12'd4056; sin_lut[19] = 12'd4007;
        sin_lut[20] = 12'd3939; sin_lut[21] = 12'd3853; sin_lut[22] = 12'd3750; sin_lut[23] = 12'd3630;
        sin_lut[24] = 12'd3495; sin_lut[25] = 12'd3346; sin_lut[26] = 12'd3185; sin_lut[27] = 12'd3013;
        sin_lut[28] = 12'd2831; sin_lut[29] = 12'd2642; sin_lut[30] = 12'd2447; sin_lut[31] = 12'd2248;
        sin_lut[32] = 12'd2048; sin_lut[33] = 12'd1847; sin_lut[34] = 12'd1648; sin_lut[35] = 12'd1453;
        sin_lut[36] = 12'd1264; sin_lut[37] = 12'd1082; sin_lut[38] = 12'd910;  sin_lut[39] = 12'd749;
        sin_lut[40] = 12'd600;  sin_lut[41] = 12'd465;  sin_lut[42] = 12'd345;  sin_lut[43] = 12'd242;
        sin_lut[44] = 12'd156;  sin_lut[45] = 12'd88;   sin_lut[46] = 12'd39;   sin_lut[47] = 12'd10;
        sin_lut[48] = 12'd0;    sin_lut[49] = 12'd10;   sin_lut[50] = 12'd39;   sin_lut[51] = 12'd88;
        sin_lut[52] = 12'd156;  sin_lut[53] = 12'd242;  sin_lut[54] = 12'd345;  sin_lut[55] = 12'd465;
        sin_lut[56] = 12'd600;  sin_lut[57] = 12'd749;  sin_lut[58] = 12'd910;  sin_lut[59] = 12'd1082;
        sin_lut[60] = 12'd1264; sin_lut[61] = 12'd1453; sin_lut[62] = 12'd1648; sin_lut[63] = 12'd1847;
    end

    wire [7:0]  phase_idx = phase_acc[31:24];
    wire [11:0] wave_sin  = sin_lut[phase_idx[7:2]];
    wire [11:0] wave_sqr  = (phase_idx < duty_cycle) ? 12'd4095 : 12'd0;

    wire [7:0]  tri_mag   = (phase_idx < 8'd128) ? {phase_idx[6:0], 1'b0} : {(8'd255 - phase_idx), 1'b0};
    wire [11:0] wave_tri  = {tri_mag, 4'd0};

    reg  [11:0] raw_sample;
    always @(*) begin
        case (wave_sel)
            2'b00:   raw_sample = wave_sin;
            2'b01:   raw_sample = wave_sqr;
            2'b10:   raw_sample = wave_tri;
            default: raw_sample = 12'd2048;
        endcase
    end

    wire [16:0] scaled_prod   = raw_sample * amp_gain;
    wire [12:0] scaled_shifted = scaled_prod[16:4];
    wire [11:0] scaled_sample = (scaled_shifted > 13'd4095) ? 12'd4095 : scaled_shifted[11:0];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_cnt  <= 32'd0;
            sample_tick <= 1'b0;
            phase_acc   <= 32'd0;
            start_trig  <= 1'b0;
            dac_data    <= 12'd2048;
        end else begin
            sample_tick <= 1'b0;
            start_trig  <= 1'b0;

            if (sample_cnt == SAMPLE_DIV - 1) begin
                sample_cnt  <= 32'd0;
                sample_tick <= 1'b1;
            end else begin
                sample_cnt  <= sample_cnt + 32'd1;
            end

            if (sample_tick) begin
                phase_acc <= phase_acc + phase_inc;
                if (!spi_busy) begin
                    dac_data   <= scaled_sample;
                    start_trig <= 1'b1;
                end
            end
        end
    end
endmodule