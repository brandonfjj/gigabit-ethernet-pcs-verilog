// validation_module.v
// Valida si un code-group recibido pertenece a la lista de símbolos permitidos.

module validation_module (
    input  wire [9:0] code,
    output reg        valid
);

    `include "decode.vh"

    always @(*) begin
        case (code)

            // COMMA (K28.5)
            `K28_5_P,
            `K28_5_N,

            // IDLE
            `IDLE_D5_6,
            `IDLE_D16_2_N,
            `IDLE_D16_2_P,

            // Ordered Sets (Start, Terminate, Reset)
            `S_PACKET_N, `S_PACKET_P,
            `T_PACKET_N, `T_PACKET_P,
            `R_PACKET_N, `R_PACKET_P,

            // DATA 10b: Solo los definidos en decode.vh
            10'b1001110100, 10'b0110001011,   // D0.0
            10'b1011010011, 10'b0100100011,   // D2.3
            10'b1110001100, 10'b0001110011,   // D7.3
            10'b1101001100, 10'b0010110011,   // D11.3
            10'b0011010101, 10'b1100100101,   // D12.2
            10'b0101110101, 10'b1010000101,   // D15.2
            10'b0010110101, 10'b1101000101,   // D20.2
            10'b1110100101, 10'b0001010101,   // D23.2
            10'b1101101001, 10'b0010011001,   // D27.1
            10'b0011101001, 10'b1100011001,   // D28.1
            10'b1011101001, 10'b0100011001:   // D29.1
                valid = 1'b1;

            default:
                valid = 1'b0;
        endcase
    end

endmodule