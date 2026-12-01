module tb_contador;
    logic       clk = 0;
    logic       rst = 1;
    logic [3:0] q;

    contador dut (.*);

    always #5 clk = ~clk;

    initial begin
        $dumpfile("Simulacao/waveform.vcd");
        $dumpvars(0, tb_contador);

        #15 rst = 0;
        #80;

        $display("Simulação concluída com sucesso!");
        $finish;
    end
endmodule
