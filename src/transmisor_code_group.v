//----------------------------------------------------------------------------------------
// Modulo de Transmisor
// Codigo encargado de pasar de 8 bits a 10 bits siguiendo los requerimientos pedidos en 
// el la clausura 36 de IEEE 802.3
//----------------------------------------------------------------------------------------

module transmisor_code_group (GTX_CLK, power_on, mr_main_reset, tx_o_set, TX_EN, tx_even, TX_OSET_INDICATE, tx_code_group, PUDR);

    `include "codes.vh"   // defines
    // Entradas del bloque
    input  wire        GTX_CLK;             // reloj de transmición
    input  wire        power_on;             
    input  wire        mr_main_reset;       // Reset principal del PCS
    input  wire [7:0]  tx_o_set;            // byte que se transmite de la maquina anterior con datos o simbolos
    input  wire        TX_EN;               // Señal de inicio 

    // Salidas del bloque 
    output reg         tx_even;             // alterna para ciclos impar/par : D16.2 / D5.6. TRUE si es par
    output reg         TX_OSET_INDICATE;    // activar codificación de nuevas órdenes   
    output reg [9:0]   tx_code_group;
    output reg         PUDR;                // PMA_UNITDATA para enviar datos al PMA

    //----------------------------
    // Variables internas
    //----------------------------
    reg [3:0]  EstPresente, ProxEstado; // Estado actual y próximo de la FSM
    reg rd, rd_next;                    // Running Disparity actual y próximo
    reg tx_en_d;                        // TX_EN retrasado un ciclo (para detección de flancos)
    reg [7:0] tx_o_set_mem;             // Sew utiliza para almacenar tx_o_set cuando no se puede procesar inmediatamente
    reg count_idles;                    // Flag: 0=primer código IDLE (/K28.5/), 1=segundo código IDLE (/Dx.y/)
    reg finish_delay_start;             // Flag: indica que se completó el delay después de /S/ y se puede enviar datos
    wire tx_en_rise = TX_EN & ~tx_en_d; // Detector de flanco de subida de TX_EN (inicio de trama)

    //----------------------------
    // Estados (one-hot)
    //----------------------------
    localparam TX_PRIMER_IDLE   = 4'b0001;  // Estado 1: Transmitir /K28.5/ (primera parte del IDLE)
    localparam TX_SEGUNDO_IDLE  = 4'b0010;  // Estado 2: Transmitir /D5.6/ o /D16.2/ (segunda parte del IDLE)
    localparam TX_START         = 4'b0100;  // Estado 3: Transmitir /S/ - Start of Packet (inicio de trama)
    localparam TX_DATA          = 4'b1000;  // Estado 4: Transmitir datos normales o /T/, /R/ (fin de trama)

    //--------------------------------------------------------------------------------------------------
    // BLOQUE SECUENCIAL: actualización de estados y registros
    //--------------------------------------------------------------------------------------------------
    always @(posedge GTX_CLK) begin
        if (power_on || mr_main_reset) begin
            EstPresente            <= TX_PRIMER_IDLE;
            rd                <= 1'b0;
            rd_next           <= 1'b1;
            tx_even           <= 1'b1;
            tx_en_d           <= 1'b0;
            tx_code_group     <= encode_8b10b(`I);
            TX_OSET_INDICATE  <= 1'b0;
            count_idles       <= 1'b0; // Reiniciar contador de idles
            tx_o_set_mem      <= 1'b0; // Reiniciar memoria de tx_o_set
            finish_delay_start <= 1'b0; // Reiniciar indicador de inicio de retraso
        end
        else if (mr_main_reset) begin
            EstPresente <= TX_PRIMER_IDLE;
        end
        else begin
            EstPresente  <= ProxEstado;
            rd      <= rd_next;
            tx_en_d <= TX_EN;

        case (ProxEstado)

            //--------------------------------------------------
            // Estado: TX_PRIMER_IDLE - Transmitir /K28.5/
            //--------------------------------------------------
            TX_PRIMER_IDLE: begin
                tx_code_group     <= encode_8b10b(`I);     // Codificar K28.5 según RD
                tx_even           <= 1'b1;                 // K28.5 siempre en ciclo PAR
                TX_OSET_INDICATE  <= 1'b0;                 // No solicitar nueva orden
                PUDR              <= 1'b1;                 // Habilitar envío a PMA
            end

            //--------------------------------------------------
            // Estado: TX_SEGUNDO_IDLE - Transmitir /D5.6/ o /D16.2/
            //--------------------------------------------------
            TX_SEGUNDO_IDLE: begin
                // Seleccionar código según próximo Running Disparity
                if (rd_next) begin
                    tx_code_group <= encode_8b10b(`D16_2); // RD positivo → D16.2
                end else begin
                    tx_code_group <= encode_8b10b(`D5_6);  // RD negativo → D5.6
                end

                tx_even <= ~tx_even;                       // Alternar ciclo par/impar

                // Detectar solicitud de inicio de transmisión
                if (TX_EN || tx_en_rise) begin
                    TX_OSET_INDICATE <= 1'b1;              // Solicitar orden para START
                end

                PUDR <= 1'b1;                              // Continuar envío a PMA
            end

            //--------------------------------------------------
            // Estado: TX_START - Secuencia de inicio de trama
            //--------------------------------------------------
            TX_START: begin
                // Secuencia de 2 ciclos para preparar el inicio
                if (!count_idles) begin
                    // Primer ciclo: enviar IDLE de transición
                    tx_code_group <= encode_8b10b(`I);     // IDLE de preparación
                    count_idles   <= 1'b1;                 // Marcar primer ciclo completado
                end else begin
                    // Segundo ciclo: preparar transmisión de datos
                    tx_code_group <= encode_8b10b(rd_next ? `D5_6 : `D16_2); // IDLE final
                    tx_o_set_mem  <= tx_o_set;             // Almacenar primer dato
                    finish_delay_start <= 1'b1;            // Secuencia START completada
                end

                tx_even          <= ~tx_even;              // Alternar ciclo de transmisión
                TX_OSET_INDICATE <= 1'b0;                  // No solicitar órdenes durante START
                PUDR             <= 1'b1;                  // Continuar envío a PMA
            end

            //--------------------------------------------------
            // Estado: TX_DATA - Transmitir datos normales
            //--------------------------------------------------
            TX_DATA: begin
                // Limpiar flags de control de secuencia
                tx_o_set_mem        <= 8'b0;               // Liberar buffer de datos
                finish_delay_start  <= 1'b0;               // Resetear flag de inicio

                // Seleccionar fuente de datos
                if (count_idles) begin
                    tx_code_group <= encode_8b10b(tx_o_set_mem); // Usar dato almacenado
                    count_idles   <= 1'b0;                 // Buffer procesado
                end else begin
                    tx_code_group <= encode_8b10b(tx_o_set);    // Usar dato actual
                end

                tx_even          <= ~tx_even;              // Alternar ciclo par/impar
                TX_OSET_INDICATE <= 1'b0;                  // No solicitar órdenes durante datos
                PUDR             <= 1'b1;                  // Continuar envío a PMA
            end

        endcase
        end
    end

    //--------------------------------------------------------------------------------
    // LÓGICA COMBINACIONAL - Próximo estado y running disparity
    //--------------------------------------------------------------------------------
    always @* begin
        // Valores por defecto
        ProxEstado = EstPresente;
        rd_next = rd;

        case (EstPresente)

            TX_PRIMER_IDLE: begin
                rd_next = get_disparity(rd, tx_code_group); // Calcular nuevo RD
                ProxEstado = TX_SEGUNDO_IDLE;               // Siempre al segundo IDLE
            end

            TX_SEGUNDO_IDLE: begin
                rd_next = get_disparity(rd, tx_code_group); // Calcular nuevo RD
                // Transición condicional por solicitud de transmisión
                if ((tx_en_rise || TX_EN) && TX_OSET_INDICATE) begin
                    ProxEstado = TX_START;                  // Iniciar secuencia de trama
                end else begin
                    ProxEstado = TX_PRIMER_IDLE;            // Continuar ciclo de IDLE
                end
            end

            TX_START: begin
                rd_next = get_disparity(rd, tx_code_group); // Calcular nuevo RD
                // Control de secuencia de 2 ciclos
                if (!finish_delay_start) begin
                    ProxEstado = TX_START;                  // Mantener en primer ciclo
                end else begin
                    ProxEstado = TX_DATA;                   // Pasar a datos
                end
            end

            TX_DATA: begin
                rd_next = get_disparity(rd, tx_code_group); // Calcular nuevo RD
                // Detectar fin de trama
                if (!TX_EN && tx_o_set == `I) begin
                    ProxEstado = TX_PRIMER_IDLE;            // Volver a IDLE
                end else begin
                    ProxEstado = TX_DATA;                   // Continuar en datos
                end
            end

        endcase
    end

    //--------------------------------------------------------------------------------
    // FUNCIÓN: Cálculo de Running Disparity
    //--------------------------------------------------------------------------------
    function [0:0] get_disparity;
        input current_rd;
        input [9:0] cg;
        integer bus_6_bits_en_1, bus_4_bits_en_1;
        integer disp_6;
        begin
            // Contar '1's en sub-bloque de 6 bits (abcdei)
            bus_6_bits_en_1 = cg[9] + cg[8] + cg[7] + cg[6] + cg[5] + cg[4];
            // Contar '1's en sub-bloque de 4 bits (fghj)  
            bus_4_bits_en_1 = cg[3] + cg[2] + cg[1] + cg[0];

            get_disparity = current_rd; // Valor por defecto

            // Cálculo de disparidad para sub-bloque de 6 bits
            if      (bus_6_bits_en_1 > 3)         disp_6 = 1'b1;
            else if (bus_6_bits_en_1 < 3)         disp_6 = 1'b0;
            else if (cg[9:4] == 6'b000111)        disp_6 = 1'b1;
            else if (cg[9:4] == 6'b111000)        disp_6 = 1'b0;
            else                                  disp_6 = current_rd; // Empate

            // Cálculo de disparidad para sub-bloque de 4 bits
            if      (bus_4_bits_en_1 > 2)         get_disparity = 1'b1;
            else if (bus_4_bits_en_1 < 2)         get_disparity = 1'b0;
            else if (cg[3:0] == 4'b0011)          get_disparity = 1'b1;
            else if (cg[3:0] == 4'b1100)          get_disparity = 1'b0;
            else                                  get_disparity = disp_6; // Empate
        end 
    endfunction

    //--------------------------------------------------------------------------------
    // FUNCIÓN: Codificación 8B/10B
    //--------------------------------------------------------------------------------
    function [9:0] encode_8b10b;
        input [7:0] data;
        begin
            // Seleccionar tabla según Running Disparity próximo
            if (rd_next) begin
                encode_8b10b = pos_encode[data];  
            end else begin
                encode_8b10b = neg_encode[data];  
            end
        end
    endfunction

endmodule
