simular:
	iverilog testbench.v -o compilacion.out
	vvp compilacion.out
	gtkwave pcs_resultados.vcd &

clean:
	rm -f compilacion.out pcs_resultados.vcd

ondas:
	gtkwave ONDAS_GTKWAVE.gtkw &
