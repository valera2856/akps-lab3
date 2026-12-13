`timescale 1ns/1ps
// =============================================================
// uart_top.v — верхній рівень для синтезу: передавач + приймач
// АКПС ЛР3, варіант 13, Лабойко В.В., КІ-401
// =============================================================
module uart_top #(
    parameter integer CLK_FREQ = 12_000_000,
    parameter integer BAUD     = 115_200
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output wire       txd,
    output wire       tx_busy,
    output wire       tx_done,
    input  wire       rxd,
    output wire [7:0] rx_data,
    output wire       rx_valid,
    output wire       rx_error
);
    uart_tx #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD)) u_tx (
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
        .tx(txd), .tx_busy(tx_busy), .tx_done(tx_done));
    uart_rx #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD)) u_rx (
        .clk(clk), .rst(rst), .rx(rxd),
        .rx_data(rx_data), .rx_valid(rx_valid), .rx_error(rx_error));
endmodule
