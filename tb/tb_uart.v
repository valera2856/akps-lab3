// =============================================================
// tb_uart.v — тестбенч UART: петля TX -> RX + негативні тести
// АКПС ЛР3, варіант 13 (UART, Verilog), Лабойко В.В., КІ-401
// =============================================================
`timescale 1ns/1ps
module tb_uart;
    localparam integer CLK_FREQ = 12_000_000;           // 12 МГц
    localparam integer BAUD     = 115_200;
    localparam integer CPB      = CLK_FREQ / BAUD;      // 104 такти/біт
    localparam real    TCLK     = 1.0e9 / CLK_FREQ;     // 83.33 нс
    localparam real    TBIT     = TCLK * CPB;

    reg clk = 1'b0, rst = 1'b1;
    always #(TCLK/2) clk = ~clk;                        // генератор такту

    reg  [7:0] tx_data = 8'h00;
    reg        tx_start = 1'b0;
    wire       txd, tx_busy, tx_done;
    reg        force_line = 1'b0, forced_val = 1'b1;    // ручне керування лінією RX
    wire       rxd = force_line ? forced_val : txd;     // петля TX -> RX
    wire [7:0] rx_data;
    wire       rx_valid, rx_error;

    uart_top #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD)) dut (
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
        .txd(txd), .tx_busy(tx_busy), .tx_done(tx_done),
        .rxd(rxd), .rx_data(rx_data), .rx_valid(rx_valid), .rx_error(rx_error));

    integer errors = 0, passed = 0, n_valid = 0, n_error = 0;
    reg [7:0] last_rx;
    always @(posedge clk) begin
        if (rx_valid) begin n_valid = n_valid + 1; last_rx = rx_data; end
        if (rx_error) n_error = n_error + 1;
    end

    task send_byte(input [7:0] b);
        integer v0;
        begin
            v0 = n_valid;
            @(posedge clk); tx_data <= b; tx_start <= 1'b1;
            @(posedge clk); tx_start <= 1'b0;
            wait (n_valid > v0);
            if (last_rx === b) begin
                passed = passed + 1;
                $display("[%t] OK    TX=0x%02h  RX=0x%02h", $time, b, last_rx);
            end else begin
                errors = errors + 1;
                $display("[%t] FAIL  TX=0x%02h  RX=0x%02h", $time, b, last_rx);
            end
            wait (!tx_busy);
            repeat (2*CPB) @(posedge clk);
        end
    endtask

    // ручна передача кадру з керованим стоп-бітом
    task raw_frame(input [7:0] b, input stop_bit);
        integer i;
        begin
            force_line = 1; forced_val = 0; #(TBIT);
            for (i = 0; i < 8; i = i + 1) begin forced_val = b[i]; #(TBIT); end
            forced_val = stop_bit; #(TBIT);
            forced_val = 1; #(3*TBIT);
            force_line = 0;
        end
    endtask

    integer k, e0, v0;
    reg [7:0] vec [0:7];
    initial begin
        $timeformat(-6, 1, " us", 9);
        $dumpfile("uart.vcd");
        $dumpvars(0, tb_uart);
        vec[0]=8'h55; vec[1]=8'hA3; vec[2]=8'h00; vec[3]=8'hFF;
        vec[4]=8'h13; vec[5]=8'h4B; vec[6]=8'h49; vec[7]=8'h01;   // 0x13 = варіант 13, "KI"
        repeat (10) @(posedge clk); rst <= 1'b0;
        repeat (10) @(posedge clk);

        $display("=== Тест 1: петля TX -> RX, 8 байтів ===");
        for (k = 0; k < 8; k = k + 1) send_byte(vec[k]);

        $display("=== Тест 2: помилка кадру (стоп-біт = 0) ===");
        e0 = n_error; v0 = n_valid;
        raw_frame(8'hC6, 1'b0);
        if (n_error == e0 + 1 && n_valid == v0) begin passed = passed + 1; $display("OK    rx_error виставлено, байт відкинуто"); end
        else begin errors = errors + 1; $display("FAIL  помилку кадру не виявлено"); end

        $display("=== Тест 3: завада (імпульс 0 коротший за пів біта) ===");
        v0 = n_valid; e0 = n_error;
        force_line = 1; forced_val = 0; #(TBIT/4); forced_val = 1; #(12*TBIT); force_line = 0;
        if (n_valid == v0 && n_error == e0) begin passed = passed + 1; $display("OK    хибного старту немає"); end
        else begin errors = errors + 1; $display("FAIL  завада прийнята як байт"); end

        $display("=== Тест 4: прийом після помилки ===");
        send_byte(8'h3C);

        $display("--------------------------------------------");
        $display("РЕЗУЛЬТАТ: пройдено %0d, помилок %0d", passed, errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        $finish;
    end
    initial begin #(TBIT*200); $display("TIMEOUT"); $finish; end
endmodule
