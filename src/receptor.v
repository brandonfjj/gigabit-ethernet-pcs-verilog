//   MÓDULO RECEPTOR PCS
//   Este módulo implementa el receptor del subnivel PCS
//   Se encarga de: decodificar 10b/8b, detectar símbolos especiales K/R/T/S, manejar el estado de sincronización y ensamblar correctamente los bytes de datos.
module receptor (
    input wire clk,  // Reloj principal
    input wire rst, // Reset del sistema
    input wire sync_status, 
    input wire carrier_detect,
    input wire [10:0] sudi,   // Entrada SUDI: 10 bits de datos + bit de paridad EVEN
    output reg [7:0] rxd,     // Byte decodificado
    output reg rx_er,         // Señal de error de recepción
    output reg rx_dv,         // Data Valid: indica si rxd contiene datos válidos
    output reg receiving      // Indica si estamos actualmente dentro de un paquete
);

`include "decode.vh"   // Se incluyen definiciones de símbolos 10b/8b (K, D, T, R, IDLE, etc.)

// Separación de campos del SUDI
wire [9:0] code_group = sudi[10:1];   // Los 10 bits del code-group
wire rx_even = sudi[0];               // Bit even que define el tipo de RD (Running Disparity)


//   FUNCIÓN de 10b a 8b
//   Convierte un code-group 10b en su equivalente 8b.
//   Si el símbolo no coincide con nada, se devuelve un carácter inválido `V`.
function [7:0] decode_10b8b;
    input [9:0] code;
    begin
        case(code)
            // Símbolos de datos válidos (pares P/N)
            `D0_0_P,   `D0_0_N:  decode_10b8b = `D0_0;
            `D27_1_P,  `D27_1_N: decode_10b8b = `D27_1;
            `D28_1_P,  `D28_1_N: decode_10b8b = `D28_1;
            `D29_1_P,  `D29_1_N: decode_10b8b = `D29_1;
            `D12_2_P,  `D12_2_N: decode_10b8b = `D12_2;
            `D15_2_P,  `D15_2_N: decode_10b8b = `D15_2;
            `D20_2_P,  `D20_2_N: decode_10b8b = `D20_2;
            `D23_2_P,  `D23_2_N: decode_10b8b = `D23_2;
            `D2_3_P,   `D2_3_N:  decode_10b8b = `D2_3;
            `D7_3_P,   `D7_3_N:  decode_10b8b = `D7_3;
            `D11_3_P,  `D11_3_N: decode_10b8b = `D11_3;
            `D15_3_P,  `D15_3_N: decode_10b8b = `D15_3;

            // Comandos especiales
            `T_PACKET_N, `T_PACKET_P: decode_10b8b = `T;
            `R_PACKET_N, `R_PACKET_P: decode_10b8b = `R;

            // IDLE
            `IDLE_D5_6,
            `IDLE_D16_2_N,
            `IDLE_D16_2_P: decode_10b8b = `I;

            // Cualquier otro: inválido
            default: decode_10b8b = `V;
        endcase
    end
endfunction

// Decodificación del símbolo recibido
wire [7:0] decoded_byte = decode_10b8b(code_group);  // Byte resultante de la decodificación


// REGISTROS Y FSM
// state: estado actual
// nxt_state: próximo estado calculado por la lógica combinacional
reg [7:0] state, nxt_state;

// code y nxt_code guardan historial del último code-group válido
reg [9:0] code, nxt_code;

reg even;  // Guarda el valor del bit rx_even del ciclo actual

// Historial de code-groups para detectar secuencias T-R-R o T-R-K
reg [9:0] prev_code1, prev_code2;

// Registros combinacionales para señales de salida
reg nxt_dv, nxt_er, nxt_receiving;
reg [7:0] nxt_rxd;

// Estados de la máquina de estados
localparam [6:0]
    LINK_FAILED   = 7'b0000001,  // No hay sincronización
    WAIT_FOR_K    = 7'b0000010,  // Esperando K28.5 para confirmar alineación
    RX_K          = 7'b0000100,  // Se recibió K28.5, esperando IDLE
    IDLE_D        = 7'b0001000,  // Estado sincronizado recibiendo IDLEs
    RX_DATA       = 7'b0010000,  // Recibiendo datos del paquete
    END_OF_PACKET = 7'b0100000,  // Se detectó final normal T-R-K
    TRR_EXTEND    = 7'b1000000;  // Secuencia extendida T-R-R


// BLOQUE SECUENCIAL
// Actualiza los registros en flanco positivo del reloj
always @(posedge clk) begin
    if (rst) begin
        // Reset general de todo el módulo
        state <= LINK_FAILED;
        rxd <= 0;
        rx_er <= 0;
        rx_dv <= 0;
        receiving <= 0;
        prev_code1 <= 0;
        prev_code2 <= 0;
    end else begin
        // Avance a estados siguientes
        state <= nxt_state;
        code <= nxt_code;

        // Actualiza historial de code-groups
        prev_code1 <= code;
        prev_code2 <= prev_code1;

        // Actualización de salidas registradas
        rxd <= nxt_rxd;
        rx_dv <= nxt_dv;
        rx_er <= nxt_er;
        receiving <= nxt_receiving;

        even <= rx_even;  // Guarda el bit even del símbolo actual
    end
end


// LÓGICA COMBINACIONAL
// Aquí se decide el próximo estado y las salidas según el estado actual y el code-group.
always @(*) begin
    nxt_state = state;        // Valor por defecto: quedarse en el mismo estado
    nxt_code = code_group;    // Actualiza el code-group actual
    nxt_rxd = rxd;            // Mantiene salida anterior
    nxt_dv = rx_dv;           // Mantiene DV
    nxt_er = rx_er;           // Mantiene error
    nxt_receiving = receiving; // Mantiene estado de recepción

    case (state)

        // ESTADO 1: LINK_FAILED
        // No hay sincronización. Espera a ver CUALQUIER código válido
        // y pasa a WAIT_FOR_K para buscar un K28.5 (coma).
        LINK_FAILED: begin
            if (code_group != 0) begin
                nxt_state = WAIT_FOR_K;
                nxt_dv = 0;
                nxt_er = 0;
            end
        end

        // ESTADO 2: WAIT_FOR_K
        // Buscamos el caracter especial K28.5 (coma), que debe venir
        // EN CICLO PAR (even = 1). Esto nos asegura alineación.
        // Si sync_status cae se debe volver a LINK_FAILED.
        WAIT_FOR_K: begin
            if ((code_group == `K28_5_N || code_group == `K28_5_P) && even) begin
                nxt_state = RX_K;
                nxt_dv = 0;
                nxt_er = 0;
            end
            else if (!sync_status) begin
                nxt_state = LINK_FAILED;
                nxt_er = 1;  // Marca error por pérdida de sincronía
            end
        end

        // ESTADO 3: RX_K
        // Después de recibir K28.5, debemos recibir un IDLE válido.
        // Si eso ocurre estamos sincronizados: IR A IDLE_D.
        RX_K: begin
            if ((code_group == `IDLE_D16_2_N ||
                 code_group == `IDLE_D16_2_P ||
                 code_group == `IDLE_D5_6) && !even)
            begin
                nxt_state = IDLE_D;  // Avanza a estado estable
            end
            else if (!sync_status)
                nxt_state = LINK_FAILED;  // Pérdida de sincronía
        end

        // ESTADO 4: IDLE_D
        // sincronizado y recibiendo IDLEs.
        // Si aparece S_PACKET inicia un paquete.
        IDLE_D: begin
            if (code_group == `K28_5_N || code_group == `K28_5_P)
                nxt_state = RX_K;  // Nuevo K28.5 → realinear

            else if (carrier_detect &&
                    (code_group == `S_PACKET_N ||
                     code_group == `S_PACKET_P))
            begin
                // Inicio de paquete detectado
                nxt_state = RX_DATA;
                nxt_rxd = 8'h55;       // Representación de símbolo S
                nxt_dv = 1;            // Datos válidos
                nxt_receiving = 1;     // Marcar que estamos en un paquete
            end
            else if (!sync_status)
                nxt_state = LINK_FAILED;  // Pérdida de sincronía
        end

        // ESTADO 5: RX_DATA
        // Recibimos los datos del paquete.
        // Se termina cuando vemos: T seguido de R y luego una coma
        // También maneja TRR_EXTEND.
        RX_DATA: begin

            // FIN NORMAL: T - R - K
            if ((prev_code2 == `T_PACKET_N || prev_code2 == `T_PACKET_P) &&
                (prev_code1 == `R_PACKET_N || prev_code1 == `R_PACKET_P) &&
                (code_group == `K28_5_N || code_group == `K28_5_P))
            begin
                nxt_state = END_OF_PACKET;  // Termina el paquete
                nxt_dv = 0;
                nxt_receiving = 0;
                nxt_rxd = 0;
            end

            // EXTENSIÓN TRR: T - R - R
            else if ((prev_code2 == `T_PACKET_N || prev_code2 == `T_PACKET_P) &&
                     (prev_code1 == `R_PACKET_N || prev_code1 == `R_PACKET_P) &&
                     (code_group == `R_PACKET_N || code_group == `R_PACKET_P))
            begin
                nxt_state = TRR_EXTEND;  // Secuencia extendida detectada
                nxt_rxd = 8'h0F;         // Valor especial para indicar TRR
                nxt_dv = 0;
            end

            else if (!sync_status)
                nxt_state = LINK_FAILED;  // Pérdida de sincronización

            else begin
                // Si es un símbolo R, envío cero; si no, envío byte decodificado
                if (code_group == `R_PACKET_N || code_group == `R_PACKET_P)
                    nxt_rxd = 8'h00;
                else
                    nxt_rxd = decoded_byte;
            end
        end

        // ESTADO 6: END_OF_PACKET
        // Si vemos una coma terminamos completamente y volvemos a IDLE.
        END_OF_PACKET: begin
            if (code_group == `K28_5_N || code_group == `K28_5_P)
                nxt_state = RX_K;   // Espera IDLE
            else if (!sync_status)
                nxt_state = LINK_FAILED;
        end

        // ESTADO 7: TRR_EXTEND
        // Esto ocurre cuando R aparece de más, antes de ver la coma.
        TRR_EXTEND: begin
            if ((prev_code2 == `R_PACKET_N || prev_code2 == `R_PACKET_P) &&
                (prev_code1 == `R_PACKET_N || prev_code1 == `R_PACKET_P) &&
                (code_group == `K28_5_N || code_group == `K28_5_P))
            begin
                nxt_state = END_OF_PACKET;  // Extensión cerrada
            end
            else if (!sync_status)
                nxt_state = LINK_FAILED;    // Pérdida de sincronía
        end

    endcase
end

endmodule

