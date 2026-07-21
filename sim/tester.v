`include "codes.vh"

module tester(
    input  [7:0] RXD, // Datos recibidos desde el PCS
    input rx_dv,
    input rx_er,
    input  [9:0] tx_code_group,  // Salida del transmisor
    output reg   TX_EN, // Habilita transmisión
    output reg   power_on, // Encendido del sistema
    output reg   gtx_clk, // Reloj
    output reg   mr_main_reset, // Reset principal
    output reg [7:0] TXD, // Datos a transmitir
    output reg   carrier_detect // Señal de portadora
);

// Generación del reloj

always begin
    #5 gtx_clk = ~gtx_clk;
end

// secuencia del tester

initial begin

    // Inicio del sistema

    power_on        = 1'b1;   // El sistema se enciende
    gtx_clk         = 1'b0;   // Arranque del reloj en nivel bajo
    mr_main_reset   = 1'b1;   // Reset global activado
    TX_EN           = 1'b0;   // Transmisor deshabilitado inicialmente
    TXD             = 8'h00;  // No se envían datos aún
    carrier_detect  = 1'b0;   // No hay señal detectada al inicio

    #10;
    mr_main_reset   = 1'b0;   // Se libera el reset
    power_on        = 1'b0;   // El sistema queda estable
    carrier_detect  = 1'b1;   // Se simula que hay señal válida en el medio físico

    #30;

    // Primera secuencia de transmisión (envío de datos)

    TX_EN = 1'b1; // Habilita la transmisión del PCS
    #50;          // Tiempo de estabilización

    // Envío de varios bytes codificados definidos en codes.vh
    TXD = `D15_2; #10;  // Byte 1
    TXD = `D12_2; #10;  // Byte 2
    TXD = `D7_2;  #10;  // Byte 3
    TXD = `D23_2; #10;  // Byte 4
    TXD = `D11_2; #10;  // Byte 5
    TXD = `D28_1; #10;  // Byte 6
    TXD = `D29_1; #10;  // Byte 7
    TXD = `D30_1; #10;  // Byte 8

    #10; // tiempo de espera para mejor visualización

    TX_EN = 1'b0;

   // Segunda secuencia: sincronización
 
    #100;
    TX_EN = 1'b1;
    #10
    TXD = `D28_1; #10;
    TXD = `D12_2; #10;
    TXD = `D7_2;  #10;
    TXD = `D15_2; #10;
    TXD = `D23_2; #10;

    TX_EN = 1'b0;

    #100;
    $finish;
end

endmodule
