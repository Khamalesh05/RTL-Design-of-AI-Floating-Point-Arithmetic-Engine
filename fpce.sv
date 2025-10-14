`include "fpm.sv"
`include "fpa.sv"

module fpce(
    input  reg clk,
    input  reg reset,
    input  reg [175:0] A, B,
    input  reg pushin,
    output reg pushout,
    output reg [10:0] Z
    );

    logic pushin_m [16];
    logic pushout_m [16];
    logic [10:0] Z_m [16];

    logic pushin_a [4];
    logic pushout_a [4];
    logic [10:0] Z_a [4];

    logic pushin_s;
    logic pushout_s;
    logic [10:0] Z_s;

    generate
        for(genvar i=0; i<16; i++) begin
            fpm m(clk, reset, A[i*11+10:i*11], B[i*11+10:i*11], pushin, pushout_m[i], Z_m[i]);
        end
    endgenerate

    generate
        for(genvar j=0; j<4; j++) begin
            assign pushin_a[j] = pushout_m[j*4+0] && pushout_m[j*4+1] && pushout_m[j*4+2] && pushout_m[j*4+3];
            fpa a(clk, reset, Z_m[j*4+0], Z_m[j*4+1], Z_m[j*4+2], Z_m[j*4+3], pushin_a[j], pushout_a[j], Z_a[j]);
        end
    endgenerate

    generate
        for(genvar k=0; k<1; k++) begin
            assign pushin_s = pushout_a[k*4+0] && pushout_a[k*4+1] && pushout_a[k*4+2] && pushout_a[k*4+3];
            fpa s(clk, reset, Z_a[k*4+0], Z_a[k*4+1], Z_a[k*4+2], Z_a[k*4+3], pushin_s, pushout, Z);
        end
    endgenerate

endmodule
