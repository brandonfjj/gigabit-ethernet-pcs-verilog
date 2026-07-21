// sincronizador.v
// Módulo para la sincronización de secuencias de código 8B/10B.
// Detecta la coma K28.5, valida los code groups, y mantiene un FSM para adquirir y mantener sincronía.

`include "validation_module.v" // Incluye el módulo de validación externo

module sincronizador (
    input  wire        clk,           // Reloj del sistema
    input  wire        rst,           // Reset asíncrono
    input  wire        signal_detect, // Señal de presencia de datos
    input  wire        mr_loopback,   // Modo loopback (evita sincronización si está activo)
    input  wire [9:0]  code_group,    // Code group 10 bits entrante

    output reg  [10:0] sudi,          // Salida SUDI: concatenación de {code_group, phase}
    output reg         sync_status     // Estado de sincronía: 1 = sincronía adquirida
);

 `include "decode.vh" // Incluye definiciones de códigos especiales, ej. K28.5


    // Definición de estados de la FSM

    localparam [3:0]
        LOSS_OF_SYNC     = 4'd0, // Sincronía perdida
        ACQUIRE_SYNC_1   = 4'd1, // Fase inicial de adquisición
        COMMA_DETECT_1   = 4'd2, // Primera detección de coma
        COMMA_DETECT_2   = 4'd3, // Segunda detección de coma
        COMMA_DETECT_3   = 4'd4, // Tercera detección de coma
        ACQUIRE_SYNC_2   = 4'd5, // Segunda fase de adquisición
        SYNC_ACQUIRED_1  = 4'd6, // Sincronía establecida
        SYNC_ACQUIRED_2  = 4'd7, // Sincronía establecida pero se cuentan errores
        SYNC_ACQUIRED_2A = 4'd8; // Etapa de verificación de buenos code groups

    // Registro de estado actual y próximo
    reg [3:0] state, next_state;


    // Señales internas para control de la FSM y contadores
 
    reg        phase_even;      // Bit de fase alternante
    reg [2:0]  good_cgs, good_cgs_n;   // Contador de code groups buenos
    reg [2:0]  bad_count, bad_count_n;  // Contador de code groups malos
    reg        next_sync_status;        // Estado siguiente de sincronía

    
    // Instanciación del validador externo
    
    wire is_valid;
    validation_module u_validator (
        .code(code_group),
        .valid(is_valid) // Señal que indica si el code group es válido
    );

    
    // Función para detectar la coma (K28.5)
    
    function is_comma;
        input [9:0] cg;
        begin
            is_comma = (cg == `K28_5_P) || (cg == `K28_5_N);
        end
    endfunction

    // Señales derivadas de la validez del code group
    wire cggood = is_valid;  // Code group válido
    wire cgbad  = ~is_valid; // Code group inválido

    
    // FSM secuencial: Flip-flops de estado
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state            <= LOSS_OF_SYNC; // Reset a estado inicial
            sync_status      <= 1'b0;         // Sincronía no adquirida
            next_sync_status <= 1'b0;
        end else begin
            state       <= next_state;        // Actualiza el estado
            sync_status <= next_sync_status;  // Actualiza la salida de sincronía
        end
    end

    
    // FSM combinacional: lógica de transición
    
    always @(*) begin
        // Inicialización de señales por defecto
        next_state        = state;
        next_sync_status  = sync_status;
        good_cgs_n        = good_cgs;
        bad_count_n       = bad_count;

        case (state)

            LOSS_OF_SYNC: begin
                // Reinicia contadores y estado de sincronía
                good_cgs_n       = 3'd0;
                bad_count_n      = 3'd0;
                next_sync_status = 1'b0;

                // Si se detecta señal y no está en loopback, inicia adquisición
                if (signal_detect && !mr_loopback)
                    next_state = ACQUIRE_SYNC_1;
            end

            ACQUIRE_SYNC_1: begin
                if (is_comma(code_group))
                    next_state = COMMA_DETECT_1; // Detecta primera coma
                else if (cggood)
                    next_state = ACQUIRE_SYNC_1; // Espera code groups válidos
                else
                    next_state = LOSS_OF_SYNC;   // Error: pérdida de sincronía
            end

            COMMA_DETECT_1: begin
                if (cggood)
                    next_state = ACQUIRE_SYNC_2;
                else begin
                    next_sync_status = 1'b0;
                    next_state = LOSS_OF_SYNC; // Code group malo: reinicia
                end
            end

            COMMA_DETECT_2: begin
                if (cggood)
                    next_state = ACQUIRE_SYNC_2;
                else begin
                    next_sync_status = 1'b0;
                    next_state = LOSS_OF_SYNC;
                end
            end

            COMMA_DETECT_3: begin
                if (cggood) begin
                    next_state = SYNC_ACQUIRED_1;
                    next_sync_status = 1'b1; // Sincronía establecida
                end else begin
                    next_state = LOSS_OF_SYNC;
                    next_sync_status = 1'b0;
                end
            end

            ACQUIRE_SYNC_2: begin
                if (is_comma(code_group))
                    next_state = COMMA_DETECT_3;
                else if (cggood)
                    next_state = ACQUIRE_SYNC_2;
                else
                    next_state = LOSS_OF_SYNC;
            end

            SYNC_ACQUIRED_1: begin
                if (cggood) begin
                    next_sync_status = 1'b1; 
                    next_state = SYNC_ACQUIRED_1;
                end else begin
                    bad_count_n = bad_count + 1; 
                    next_state = SYNC_ACQUIRED_2; // Cuenta errores
                end
            end

            SYNC_ACQUIRED_2: begin
                if (bad_count < 5) begin
                    if (cggood) begin
                        good_cgs_n = good_cgs + 1; 
                        next_state = SYNC_ACQUIRED_2A;
                    end else begin
                        bad_count_n = bad_count + 1;
                        next_sync_status = 1'b1;
                        next_state = SYNC_ACQUIRED_2;
                    end
                end else begin
                    next_sync_status = 1'b0;
                    next_state = LOSS_OF_SYNC; // Demasiados errores, reinicia
                end
            end

            SYNC_ACQUIRED_2A: begin
                if (cggood && (good_cgs == 3)) begin
                    next_state = SYNC_ACQUIRED_1; // Retorna a sincronía estable
                    bad_count_n = 3'd0;
                    good_cgs_n  = 3'd0;
                end else if (cggood) begin
                    good_cgs_n = good_cgs + 1; // Contador de code groups buenos
                end else begin
                    bad_count_n = bad_count + 1;
                    next_sync_status = 1'b1;
                    good_cgs_n = 3'd0;
                    next_state = SYNC_ACQUIRED_2; // Error intermedio
                end
            end

            default: begin
                next_state = LOSS_OF_SYNC;
                next_sync_status = 1'b0;
            end
        endcase
    end


    // Control del bit de fase

    // Alterna el bit de fase salvo durante detección de coma
    always @(posedge clk or posedge rst) begin
        if (rst)
            phase_even <= 1'b1;
        else if (state == COMMA_DETECT_1 || state == COMMA_DETECT_2 || state == COMMA_DETECT_3)
            phase_even <= 1'b1; // Reinicia fase en detección de coma
        else
            phase_even <= ~phase_even; // Alterna fase
    end


    // Contadores de code groups buenos y malos

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            good_cgs  <= 3'd0;
            bad_count <= 3'd0;
        end else begin
            good_cgs  <= good_cgs_n;
            bad_count <= bad_count_n;
        end
    end


    // Salida SUDI: concatenación de code_group + fase
 
    always @(posedge clk or posedge rst) begin
        if (rst)
            sudi <= 11'd0; // Reset de salida
        else if (cgbad)
            sudi <= 11'd0; // Code group inválido -> salida cero
        else
            sudi <= {code_group, phase_even}; // Concatenación code_group + fase
    end

endmodule
