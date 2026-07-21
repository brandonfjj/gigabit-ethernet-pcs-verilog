`ifndef DECODE_VH
`define DECODE_VH

//   COMMA (K28.5)

`define K28_5_N 10'b0011111010
`define K28_5_P 10'b1100000101

//   IDLES

`define IDLE_D5_6      10'b1010010110
`define IDLE_D16_2_N   10'b0110110101
`define IDLE_D16_2_P   10'b1001000101

//   PACKET SYMBOLS

`define S_PACKET_N 10'b1101100001
`define S_PACKET_P 10'b0010011110

`define T_PACKET_N 10'b1011100001
`define T_PACKET_P 10'b0100011110

`define R_PACKET_N 10'b1110100001
`define R_PACKET_P 10'b0001011110

//   8-bit OUTPUT VALUES

`define T 8'hFD
`define V 8'hFE
`define R 8'hF7
`define I 8'hBC

`define D0_0  8'h00
`define D27_1 8'h3B
`define D28_1 8'h3C
`define D29_1 8'h3D
`define D12_2 8'h4C
`define D15_2 8'h4F
`define D20_2 8'h54
`define D23_2 8'h57
`define D2_3  8'h62
`define D7_3  8'h67
`define D11_3 8'h6B
`define D15_3 8'h6F

//   10-bit VARIANTS (Running Disparity)

`define D0_0_P   10'b1001110100
`define D0_0_N   10'b0110001011

`define D27_1_P  10'b1101101001
`define D27_1_N  10'b0010011001

`define D28_1_P  10'b0011101001
`define D28_1_N  10'b1100011001

`define D29_1_P  10'b1011101001
`define D29_1_N  10'b0100011001

`define D12_2_P  10'b0011010101
`define D12_2_N  10'b1100100101

`define D15_2_P  10'b0101110101
`define D15_2_N  10'b1010000101

`define D20_2_P  10'b0010110101
`define D20_2_N  10'b1101000101

`define D23_2_P  10'b1110100101
`define D23_2_N  10'b0001010101

`define D2_3_P   10'b1011010011
`define D2_3_N   10'b0100100011

`define D7_3_P   10'b1110001100
`define D7_3_N   10'b0001110011

`define D11_3_P  10'b1101001100
`define D11_3_N  10'b0010110011

`define D15_3_P  10'b0101110011
`define D15_3_N  10'b1010000011

//   FUNCTION decode_10b8b


function [7:0] decode_10b8b;
    input [9:0] code;
    begin
        case(code)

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

            `T_PACKET_N, `T_PACKET_P: decode_10b8b = `T;
            `R_PACKET_N, `R_PACKET_P: decode_10b8b = `R;

            `IDLE_D5_6,
            `IDLE_D16_2_N,
            `IDLE_D16_2_P: decode_10b8b = `I;

            default: decode_10b8b = `V;

        endcase
    end
endfunction

`endif
