module spi_master #(
    parameter integer CLK_DIV = 8
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        start_trig,
    input  wire [11:0] din,
    output reg         sclk,
    output reg         mosi,
    output reg         cs_n,
    output reg         busy,
    output reg         done
);

    localparam [1:0] IDLE = 2'd0,
                     HIGH = 2'd1,
                     LOW  = 2'd2;

    reg [1:0]  state;
    reg [15:0] shift_reg;
    reg [4:0]  bit_cnt;
    reg [31:0] div_cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            shift_reg <= 16'd0;
            bit_cnt   <= 5'd0;
            div_cnt   <= 32'd0;
            sclk      <= 1'b0;
            mosi      <= 1'b0;
            cs_n      <= 1'b1;
            busy      <= 1'b0;
            done      <= 1'b0;
        end else begin
            done <= 1'b0;

            case (state)
                IDLE: begin
                    sclk    <= 1'b0;
                    cs_n    <= 1'b1;
                    busy    <= 1'b0;
                    div_cnt <= 32'd0;
                    bit_cnt <= 5'd0;

                    if (start_trig) begin
                        shift_reg <= {4'b0011, din};
                        mosi      <= 1'b0;
                        cs_n      <= 1'b0;
                        busy      <= 1'b1;
                        state     <= HIGH;
                    end
                end

                HIGH: begin
                    sclk <= 1'b1;
                    if (div_cnt == CLK_DIV - 1) begin
                        div_cnt <= 32'd0;
                        sclk    <= 1'b0;
                        state   <= LOW;
                    end else begin
                        div_cnt <= div_cnt + 32'd1;
                    end
                end

                LOW: begin
                    if (div_cnt == CLK_DIV - 1) begin
                        div_cnt <= 32'd0;
                        if (bit_cnt == 5'd15) begin
                            cs_n  <= 1'b1;
                            mosi  <= 1'b0;
                            busy  <= 1'b0;
                            done  <= 1'b1;
                            state <= IDLE;
                        end else begin
                            mosi    <= shift_reg[14 - bit_cnt];
                            bit_cnt <= bit_cnt + 5'd1;
                            state   <= HIGH;
                        end
                    end else begin
                        div_cnt <= div_cnt + 32'd1;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule