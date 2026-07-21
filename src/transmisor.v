`include "transmisor_code_group.v"
`include "transmisor_ordered_set.v"

module transmisor (
    input  wire        GTX_CLK,
    input  wire        power_on,
    input  wire        mr_main_reset,
    input  wire [7:0]  TXD,
    input  wire        TX_EN,
    output wire [9:0]  tx_code_group,
    output wire        transmitting,
    output wire        PUDR
);

    // Señales internas
    wire TX_OSET_INDICATE;
    wire tx_even;
    wire [7:0] tx_o_set;
    wire transmitting_temp;

    // Instancia de ordered set
    transmisor_ordered_set u_transmisor_ordered_set (
        .power_on(power_on),
        .mr_main_reset(mr_main_reset),
        .TX_EN(TX_EN),
        .TX_OSET_INDICATE(TX_OSET_INDICATE),
        .tx_even(tx_even),
        .GTX_CLK(GTX_CLK),
        .TXD(TXD),
        .transmitting(transmitting_temp),
        .tx_o_set(tx_o_set)
    );

    // Instancia del codificador 8b/10b
    transmisor_code_group u_transmisor_code_group (
        .power_on(power_on),
        .TX_EN(TX_EN),
        .mr_main_reset(mr_main_reset),
        .tx_even(tx_even),
        .GTX_CLK(GTX_CLK),
        .tx_o_set(tx_o_set),
        .TX_OSET_INDICATE(TX_OSET_INDICATE),
        .tx_code_group(tx_code_group),
        .PUDR(PUDR)
    );

    assign transmitting = transmitting_temp;

endmodule
