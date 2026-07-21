`include "PCS.v"
`include "tester.v"

module testbench;

    // Señales internas de interconexión entre el PCS y el tester
    wire [7:0] txd;            // Byte que el tester envía al PCS
    wire       power_on;       // Señal de encendido del sistema
    wire       gtx_clk;        // Reloj principal del PCS
    wire       mr_main_reset;  // Reset del sistema
    wire       tx_en;          // Habilita la transmisión dentro del PCS
    wire [9:0] tx_code_group;  // Code-group generado por el transmisor
    wire       rx_er;          // Error detectado en recepción
    wire       rx_dv;          // Señal de dato válido en recepción
    wire [7:0] rxd;            // Byte recibido desde el receptor
    wire       carrier_detect; // Señal que indica portadora válida

    // Instancia del módulo PCS (DUT)
    // El loopback se simula conectando tx_code_group → rx_code_group
    PCS dut (
        .txd           (txd),
        .power_on      (power_on),
        .gtx_clk       (gtx_clk),
        .carrier_detect(carrier_detect),
        .mr_main_reset (mr_main_reset),
        .tx_en         (tx_en),
        .rx_code_group (tx_code_group),
        .tx_code_group (tx_code_group),
        .rxd           (rxd),
        .rx_dv         (rx_dv),
        .rx_er         (rx_er)
    );

    // Instancia del tester (genera reloj, reset y estímulos)
    tester u_tester (
        .RXD           (rxd),
        .rx_dv         (rx_dv),
        .rx_er         (rx_er),
        .tx_code_group (tx_code_group),
        .TX_EN         (tx_en),
        .power_on      (power_on),
        .gtx_clk       (gtx_clk),
        .mr_main_reset (mr_main_reset),
        .TXD           (txd),
        .carrier_detect(carrier_detect)
    );

    // Archivo de salida y tiempo de simulación
    initial begin
        $dumpfile("pcs_resultados.vcd"); // Archivo para GTKWave
        $dumpvars(-1, testbench);        // Guardar todas las señales del testbench
        #2000 $finish;                   // Finaliza tras 2000 unidades de tiempo
    end

endmodule
