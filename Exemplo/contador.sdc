# Exemplo: período de clock de 10 ns.
# Ajuste o nome do porto e a frequência conforme o objetivo físico.
create_clock -name clk -period 10 [get_ports clk]
set_input_delay  1 -clock clk [get_ports rst]
set_output_delay 1 -clock clk [get_ports q]
