`timescale 1ns/1ps
// =============================================================
// uart_tx.v — передавач UART (8N1)
// АКПС ЛР3, варіант 13 (UART, Verilog), Лабойко В.В., КІ-401
// Кадр: 1 старт-біт (0), 8 біт даних (LSB першим), 1 стоп-біт (1)
// =============================================================
module uart_tx #(
    parameter integer CLK_FREQ = 12_000_000,       // тактова частота, Гц
    parameter integer BAUD     = 115_200,          // швидкість, біт/с
    parameter integer CLKS_PER_BIT = CLK_FREQ / BAUD
)(
    input  wire       clk,
    input  wire       rst,        // синхронний скид, активний 1
    input  wire       tx_start,   // імпульс: почати передачу tx_data
    input  wire [7:0] tx_data,
    output reg        tx,         // лінія TxD (у спокої = 1)
    output wire       tx_busy,    // йде передача
    output reg        tx_done     // імпульс 1 такт після стоп-біта
);
    // Стани скінченного автомата
    localparam [1:0] S_IDLE  = 2'd0,
                     S_START = 2'd1,
                     S_DATA  = 2'd2,
                     S_STOP  = 2'd3;

    localparam integer CW = $clog2(CLKS_PER_BIT);

    reg [1:0]    state;
    reg [CW-1:0] clk_cnt;   // лічильник тактів у межах біта (генератор бодів)
    reg [2:0]    bit_idx;   // номер біта даних 0..7
    reg [7:0]    shreg;     // зсувний регістр даних

    wire bit_end = (clk_cnt == CLKS_PER_BIT - 1);

    assign tx_busy = (state != S_IDLE);

    always @(posedge clk) begin
        if (rst) begin
            state   <= S_IDLE;
            tx      <= 1'b1;
            clk_cnt <= 0;
            bit_idx <= 0;
            shreg   <= 8'h00;
            tx_done <= 1'b0;
        end else begin
            tx_done <= 1'b0;
            case (state)
                S_IDLE: begin
                    tx      <= 1'b1;
                    clk_cnt <= 0;
                    bit_idx <= 0;
                    if (tx_start) begin       // захоплення даних
                        shreg <= tx_data;
                        state <= S_START;
                    end
                end
                S_START: begin                 // старт-біт = 0
                    tx <= 1'b0;
                    if (bit_end) begin clk_cnt <= 0; state <= S_DATA; end
                    else clk_cnt <= clk_cnt + 1'b1;
                end
                S_DATA: begin                  // 8 біт, молодший першим
                    tx <= shreg[bit_idx];
                    if (bit_end) begin
                        clk_cnt <= 0;
                        if (bit_idx == 3'd7) state <= S_STOP;
                        else bit_idx <= bit_idx + 1'b1;
                    end else clk_cnt <= clk_cnt + 1'b1;
                end
                S_STOP: begin                  // стоп-біт = 1
                    tx <= 1'b1;
                    if (bit_end) begin
                        clk_cnt <= 0;
                        tx_done <= 1'b1;
                        state   <= S_IDLE;
                    end else clk_cnt <= clk_cnt + 1'b1;
                end
            endcase
        end
    end
endmodule
