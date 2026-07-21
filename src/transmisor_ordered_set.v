
module transmisor_ordered_set (power_on, mr_main_reset, TX_EN, TX_OSET_INDICATE, tx_even, GTX_CLK, TXD, transmitting, tx_o_set);

    `include "codes.vh"
    // Entradas del bloque
    input wire GTX_CLK;             // reloj de transmición
    input wire power_on;             
    input wire mr_main_reset;       // Reset principal del PCS
    input wire TX_OSET_INDICATE;
    input wire TX_EN;               // Señal de inicio
    input wire tx_even; 
    input wire [7:0] TXD;

    // Salidas del bloque
    output reg      transmitting;            // byte que se transmite de la maquina anterior con datos o simbolos   
    output reg [7:0] tx_o_set;

    //----------------------------
    // Variables internas
    //----------------------------
    reg [5:0] ProxEstado, EstPresente;
    reg [7:0] tx_o_set_next;

    //----------------------------
    // Estados (one-hot)
    //----------------------------
    localparam XMIT_DATA             = 6'b000001; // Estado de reposo
    localparam START_OF_PACKET       = 6'b000010; // Estado: transmitir /S/ (Start of Packet)
    localparam TX_DATA               = 6'b000100; // Estado: transmitir datos
    localparam END_OF_PACKET_NOEXT   = 6'b001000; // Estado: transmitir /T/ 
    localparam EPD2_NOEXT            = 6'b010000; // Estado: transmitir secuencia de cierre parte 2
    localparam EPD3                  = 6'b100000; // Estado: transmitir secuencia de cierre parte 3 

    //--------------------------------------------------------------------------------------------------
    // BLOQUE SECUENCIAL: actualización de estados y registros
    //--------------------------------------------------------------------------------------------------
    always @(posedge GTX_CLK) begin
        if (mr_main_reset || power_on) begin
            EstPresente <= XMIT_DATA;
            tx_o_set    <= `I;
        end else begin
            EstPresente <= ProxEstado;
        end

        if ( TX_OSET_INDICATE) begin
            tx_o_set     <= `S; 
            EstPresente  <= START_OF_PACKET; 
        end else begin
            tx_o_set     <= tx_o_set_next; 
        end

    end

    //--------------------------------------------------------------------------------
    // LÓGICA COMBINACIONAL - Próximo estado
    //--------------------------------------------------------------------------------
    always @(*) begin
        // Valores iniciales de referencia
        ProxEstado   = EstPresente; // Se parte del estado actual como base
        transmitting = 1'b0;        // La transmisión comienza deshabilitada
        tx_o_set_next = `I;         // El primer símbolo a enviar es IDLE

        case (EstPresente)
            XMIT_DATA: begin
                transmitting = 1'b0; // En este estado no se envían tramas activas
                if (TX_EN && TX_OSET_INDICATE ) begin
                    tx_o_set_next = `S;             // Insertar el símbolo de inicio de paquete
                    ProxEstado    = START_OF_PACKET; // Pasar al estado que marca el arranque de la trama
                end else begin
                    tx_o_set_next = `I;           // Mantener la transmisión en IDLE
                    ProxEstado    = XMIT_DATA;    // Continuar en el estado de espera
                end
            end

            START_OF_PACKET: begin
                transmitting = 1'b1; // Se activa la transmisión de datos
                if (TX_EN) begin
                    tx_o_set_next = TXD;             // Cargar el primer byte de datos
                    ProxEstado    = TX_DATA;         // Avanzar al estado de envío de datos
                end else begin
                    tx_o_set_next = `T; // Transmitir /T/
                    ProxEstado = END_OF_PACKET_NOEXT; // Si no hay datos, pasar al cierre de trama
                end
            end

            TX_DATA: begin
                if (TX_EN) begin
                    tx_o_set_next = TXD;          // Continuar enviando datos
                    ProxEstado    = TX_DATA;      // Permanecer en el estado de transmisión
                end else begin
                    tx_o_set_next = `T;           // Insertar delimitador de fin de trama
                    ProxEstado    = END_OF_PACKET_NOEXT; // Pasar al estado de cierre sin extensión
                end
            end

            END_OF_PACKET_NOEXT: begin
                if (!tx_even) begin
                    transmitting = 1'b0;          // Señal de transmisión apagada
                end
                tx_o_set_next = `R;               // Enviar símbolo /T/
                ProxEstado    = EPD2_NOEXT;       // Avanzar al segundo estado de cierre
            end

            EPD2_NOEXT: begin
                transmitting = 1'b0;              // No se transmiten datos en este estado
                if (!tx_even) begin
                    tx_o_set_next = `R;           // Insertar símbolo de extensión /R/
                    ProxEstado    = EPD3;         // Pasar al tercer estado de cierre
                end else begin
                    tx_o_set_next = `I;           // Volver a transmitir IDLE
                    ProxEstado    = XMIT_DATA;    // Regresar al estado de espera
                end
            end

            EPD3: begin
                tx_o_set_next = `I;               // Enviar IDLE
                ProxEstado    = XMIT_DATA;        // Retornar al estado de transmisión de IDLEs
            end

            default: begin
                ProxEstado = XMIT_DATA;           // Estado por defecto: transmisión en IDLE
            end
        endcase
    end
endmodule
