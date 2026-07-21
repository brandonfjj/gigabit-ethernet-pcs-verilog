// codes.vh - Definición de códigos 8B/10B para 1000BASE-X

`ifndef CODES_VH
`define CODES_VH

// `S representa el delimitador que marca el inicio de una trama Ethernet
`define S 8'hFB 
// `D es un identificador genérico para bloques de datos válidos
`define D 4'hD  
// `V se utiliza para señalar una condición de error en la transmisión
`define V 8'hFE 
// `R extiende la señal de portadora tras finalizar una trama
`define R 8'hF7 
// `I es el símbolo de inactividad que se transmite cuando no hay datos
`define I 8'hBC 
// `T indica el final de una trama transmitida
`define T 8'hFD

// `D5_6 y `D16_2 son símbolos de datos que se alternan durante la transmisión de IDLEs
`define D5_6 8'hC5 
`define D16_2 8'h50 


//Datos para la codificación de 8b10b
`define D28_1 8'h3C  // Código para D28.1
`define D29_1 8'h3D  // Código para D29.1
`define D30_1 8'h3E  // Código para D30.1
`define D31_1 8'h3F  // Código para D31.1

`define D0_2  8'h40  // Código para D0.2
`define D1_2  8'h41
`define D2_2  8'h42
`define D3_2  8'h43
`define D4_2  8'h44
`define D5_2  8'h45
`define D6_2  8'h46
`define D7_2  8'h47
`define D8_2  8'h48
`define D9_2  8'h49
`define D10_2 8'h4A
`define D11_2 8'h4B
`define D12_2 8'h4C
`define D13_2 8'h4D
`define D14_2 8'h4E
`define D15_2 8'h4F

//------------------------------------
// Tablas de codificación
//------------------------------------

reg [9:0] pos_encode[0:255];
reg [9:0] neg_encode[0:255];

initial begin
    // Iniciar con los caracteres especiales
    neg_encode[`S] = 10'b110110_1000;
    pos_encode[`S] = 10'b001001_0111;

    neg_encode[`T] = 10'b101110_1000;
    pos_encode[`T] = 10'b010001_0111;

    neg_encode[`V] = 10'b011110_1000;
    pos_encode[`V] = 10'b100001_0111;

    neg_encode[`R] = 10'b111010_1000;
    pos_encode[`R] = 10'b000101_0111;

    // Datos para el idle
    neg_encode[`I] = 10'b001111_1010;
    pos_encode[`I] = 10'b110000_0101;
    
    neg_encode[`D5_6] = 10'b101001_0110;
    pos_encode[`D5_6] = 10'b101001_0110;

    neg_encode[`D16_2] = 10'b011011_0101;
    pos_encode[`D16_2] = 10'b100100_0101;

    //DATOS

    // D28.1 (0x3C) - Tabla 36-1b
    neg_encode[`D28_1] = 10'b001110_1001;
    pos_encode[`D28_1] = 10'b001110_1001;  // Mismo para ambos RD

    // D29.1 (0x3D) - Tabla 36-1b  
    neg_encode[`D29_1] = 10'b101110_1001;
    pos_encode[`D29_1] = 10'b010001_1001;

    // D30.1 (0x3E) - Tabla 36-1b
    neg_encode[`D30_1] = 10'b011110_1001;
    pos_encode[`D30_1] = 10'b100001_1001;

    // D31.1 (0x3F) - Tabla 36-1b
    neg_encode[`D31_1] = 10'b101011_1001;
    pos_encode[`D31_1] = 10'b010100_1001;

    // D0.2 (0x40) - Tabla 36-1b
    neg_encode[`D0_2] = 10'b100111_0101;
    pos_encode[`D0_2] = 10'b011000_0101;

    // D1.2 (0x41) - Tabla 36-1b
    neg_encode[`D1_2] = 10'b011101_0101;
    pos_encode[`D1_2] = 10'b100010_0101;

    // D2.2 (0x42) - Tabla 36-1b
    neg_encode[`D2_2] = 10'b101101_0101;
    pos_encode[`D2_2] = 10'b010010_0101;

    // D3.2 (0x43) - Tabla 36-1b
    neg_encode[`D3_2] = 10'b110001_0101;
    pos_encode[`D3_2] = 10'b110001_0101;  // Mismo para ambos RD

    // D4.2 (0x44) - Tabla 36-1b
    neg_encode[`D4_2] = 10'b110101_0101;
    pos_encode[`D4_2] = 10'b001010_0101;

    // D5.2 (0x45) - Tabla 36-1b
    neg_encode[`D5_2] = 10'b101001_0101;
    pos_encode[`D5_2] = 10'b101001_0101;  // Mismo para ambos RD

    // D6.2 (0x46) - Tabla 36-1b
    neg_encode[`D6_2] = 10'b011001_0101;
    pos_encode[`D6_2] = 10'b011001_0101;  // Mismo para ambos RD

    // D7.2 (0x47) - Tabla 36-1b
    neg_encode[`D7_2] = 10'b111000_0101;
    pos_encode[`D7_2] = 10'b000111_0101;

    // D8.2 (0x48) - Tabla 36-1b
    neg_encode[`D8_2] = 10'b111001_0101;
    pos_encode[`D8_2] = 10'b000110_0101;

    // D9.2 (0x49) - Tabla 36-1b
    neg_encode[`D9_2] = 10'b100101_0101;
    pos_encode[`D9_2] = 10'b100101_0101;  // Mismo para ambos RD

    // D10.2 (0x4A) - Tabla 36-1b
    neg_encode[`D10_2] = 10'b010101_0101;
    pos_encode[`D10_2] = 10'b010101_0101;  // Mismo para ambos RD

    // D11.2 (0x4B) - Tabla 36-1b
    neg_encode[`D11_2] = 10'b110100_0101;
    pos_encode[`D11_2] = 10'b110100_0101;  // Mismo para ambos RD

    // D12.2 (0x4C) - Tabla 36-1b
    neg_encode[`D12_2] = 10'b001101_0101;
    pos_encode[`D12_2] = 10'b001101_0101;  // Mismo para ambos RD

    // D13.2 (0x4D) - Tabla 36-1b
    neg_encode[`D13_2] = 10'b101100_0101;
    pos_encode[`D13_2] = 10'b101100_0101;  // Mismo para ambos RD

    // D14.2 (0x4E) - Tabla 36-1b
    neg_encode[`D14_2] = 10'b011100_0101;
    pos_encode[`D14_2] = 10'b011100_0101;  // Mismo para ambos RD

    // D15.2 (0x4F) - Tabla 36-1b
    neg_encode[`D15_2] = 10'b010111_0101;
    pos_encode[`D15_2] = 10'b101000_0101;

end

`endif