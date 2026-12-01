# Restricoes de posicionamento dos pinos de entrada
# Entradas: clk e rst

set_io_pin_constraint \
    -direction input \
    -region bottom:*

# Restricoes de posicionamento dos pinos de saida
# Saida: q[3:0]

set_io_pin_constraint \
    -direction output \
    -region right:*
