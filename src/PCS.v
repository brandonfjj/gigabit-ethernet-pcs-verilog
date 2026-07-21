`include "transmisor.v"        // Inclusión del módulo del transmisor
`include "sincronizador.v"     // Inclusión del módulo del sincronizador
`include "receptor.v"          // Inclusión del módulo del receptor

module PCS (
    input wire gtx_clk,           // Reloj principal del sistema
    input wire power_on,          // Señal de encendido del sistema
    input wire mr_main_reset,     // Reset principal del PCS
    input wire tx_en,             // Habilitador de transmisión
    input wire [7:0] txd,         // Datos a transmitir (8 bits)
    input wire carrier_detect,    // Indica si hay señal detectada en el medio físico
    input wire [9:0] rx_code_group, // Code-group 10b recibido desde la capa PMA

    output wire [9:0] tx_code_group, // Code-group 10b enviado al PMA
    output wire [7:0] rxd,           // Byte recibido y decodificado
    output wire rx_dv,               // Data Valid: indica dato válido recibido
    output wire rx_er                // Señal de error en la recepción
);

wire PUDR;           // Señal de "Power-Up Detect Reset" generada por el transmisor
wire transmitting;   // Indica si el transmisor está enviando un frame
wire sync_ok;        // Indica si el sincronizador logró la alineación del código
wire receiving;      // Indica si el receptor está recibiendo un paquete
wire [10:0] sudi;    // Salida del sincronizador (SUDI: 10 bits + paridad)

// SINCRONIZADOR
// Toma los code-groups del lado receptor y determina la sincronización.
// También genera la señal SUDI para el módulo receptor.
sincronizador u_sincronizador (
    .clk(gtx_clk),
    .rst(mr_main_reset),
    .signal_detect(PUDR),       // Señal que indica si el transmisor está activo
    .code_group(rx_code_group), // Entrada 10b desde el PMA
    .sudi(sudi),                // Salida SUDI (10b + even)
    .sync_status(sync_ok)       // Estado de sincronización
);

// TRANSMISOR
// Se encarga de codificar 8b/10b y generar los code-groups hacia el PMA.
transmisor u_transmisor (
    .GTX_CLK(gtx_clk),
    .power_on(power_on),
    .mr_main_reset(mr_main_reset),
    .TXD(txd),                   // Datos a transmitir
    .TX_EN(tx_en),               // Habilita la transmisión
    .tx_code_group(tx_code_group), // Code-group generado
    .transmitting(transmitting),   // Indica si se está transmitiendo un paquete
    .PUDR(PUDR)                    // Señal derivada del módulo para el PMA
);

// RECEPTOR
// Decodifica los code-groups 10b/8b, detecta control, errores y genera RXD, RX_DV y RX_ER.
receptor u_receptor (
    .clk(gtx_clk),
    .rst(mr_main_reset),
    .sync_status(sync_ok),     // Estado de sincronización del sincronizador
    .carrier_detect(carrier_detect), // Detecta actividad en el medio físico
    .sudi(sudi),               // Entrada 10b proveniente del sincronizador
    .rxd(rxd),                 // Byte decodificado
    .rx_er(rx_er),             // Indica error en recepción
    .rx_dv(rx_dv),             // Indica dato válido
    .receiving(receiving)      // Indica si un paquete se está recibiendo
);

endmodule

