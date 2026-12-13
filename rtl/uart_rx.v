`timescale 1ns/1ps
// =============================================================
// uart_rx.v — приймач UART (8N1) з вибіркою в середині біта
// АКПС ЛР3, варіант 13 (UART, Verilog), Лабойко В.В., КІ-401
// =============================================================
module uart_rx #(
    parameter integer CLK_FREQ = 12_000_000,
    parameter integer BAUD     = 115_200,
    parameter integer CLKS_PER_BIT = CLK_FREQ / BAUD
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       rx,          // лінія RxD (асинхронна)
    output reg  [7:0] rx_data,     // прийнятий байт
    output reg        rx_valid,    // імпульс: байт прийнято коректно
    output reg        rx_error     // імпульс: помилка кадру (стоп-біт = 0)
);
    localparam [1:0] S_IDLE  = 2'd0,
                     S_START = 2'd1,
                     S_DATA  = 2'd2,
                     S_STOP  = 2'd3;
    localparam integer CW   = $clog2(CLKS_PER_BIT);
    localparam integer HALF = (CLKS_PER_BIT - 1) / 2;

    // Двотригерний синхронізатор проти метастабільності
    reg rx_s1 = 1'b1, rx_s2 = 1'b1;
    always @(posedge clk) begin
        rx_s1 <= rx;
        rx_s2 <= rx_s1;
    end

    reg [1:0]    state;
    reg [CW-1:0] clk_cnt;
    reg [2:0]    bit_idx;
    reg [7:0]    shreg;

    always @(posedge clk) begin
        if (rst) begin
            state    <= S_IDLE;
            clk_cnt  <= 0;
            bit_idx  <= 0;
            shreg    <= 8'h00;
            rx_data  <= 8'h00;
            rx_valid <= 1'b0;
            rx_error <= 1'b0;
        end else begin
            rx_valid <= 1'b0;
            rx_error <= 1'b0;
            case (state)
                S_IDLE: begin
                    clk_cnt <= 0;
                    bit_idx <= 0;
                    if (rx_s2 == 1'b0) state <= S_START;   // спад = можливий старт
                end
                S_START: begin                                // перевірка в середині старт-біта
                    if (clk_cnt == HALF) begin
                        clk_cnt <= 0;
                        state   <= (rx_s2 == 1'b0) ? S_DATA : S_IDLE;  // відсіювання завади
                    end else clk_cnt <= clk_cnt + 1'b1;
                end
                S_DATA: begin                                 // вибірка в середині кожного біта
                    if (clk_cnt == CLKS_PER_BIT - 1) begin
                        clk_cnt <= 0;
                        shreg   <= {rx_s2, shreg[7:1]};       // LSB першим
                        if (bit_idx == 3'd7) state <= S_STOP;
                        else bit_idx <= bit_idx + 1'b1;
                    end else clk_cnt <= clk_cnt + 1'b1;
                end
                S_STOP: begin
                    if (clk_cnt == CLKS_PER_BIT - 1) begin
                        clk_cnt <= 0;
                        state   <= S_IDLE;
                        if (rx_s2) begin rx_data <= shreg; rx_valid <= 1'b1; end
                        else         rx_error <= 1'b1;          // помилка кадру
                    end else clk_cnt <= clk_cnt + 1'b1;
                end
            endcase
        end
    end
endmodule
