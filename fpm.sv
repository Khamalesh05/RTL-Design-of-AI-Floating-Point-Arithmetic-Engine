// Abhiram Reddy Duvvuru
// 09-19-2024
// San Jose State University

module fpm (clk, reset, A, B, pushin, pushout, Z);

    input wire clk;
    input wire reset;
    input wire [10:0] A, B;
    input wire pushin;
    output reg pushout;
    output reg [10:0] Z;

    // Internal signals
    reg [6:0]  exp, exp_d;
    reg [5:0]  p00, p01, p10, p11;
    reg [5:0]  p00_d, p01_d, p10_d, p11_d;
    reg [6:0]  expS, expS_d;
    reg [11:0] mantP, mantP_d;
    reg enT, enT_d;
    reg sign, sign_d, signX, signX_d;
    reg zeA, zeA_d, zeB, zeB_d;
    reg en, en_d;
    logic [10:0] Z_d;
    logic pushout_d;
    enum {RESET, MULT_SHIFT} sm_cs, sm_ns;

    reg [5:0] Bias = 6'b001111;  // Bias for exponent +15

    parameter EX_MAX = 7'b0011110;     // Max exponent value for overflow
    parameter EX_MIN = 7'b0000010;     // Min exponent value for underflow

	assign Z = Z_d;
	assign pushout = pushout_d;

	always @(posedge clk or posedge reset) begin
		if(reset) begin
			sign  <= #1 0;
			signX <= #1 0;
			exp   <= #1 0;
			expS  <= #1 0;
			mantP <= #1 0;
			zeA   <= #1 0;
			zeB   <= #1 0;
			sm_cs <= #1 RESET;
			en    <= #1 0;
			enT   <= #1 0;
			p00   <= #1 0;
			p01   <= #1 0;
			p10   <= #1 0;
			p11   <= #1 0;
		end
		else begin
			sign  <= #1 sign_d;
			signX <= #1 signX_d;
			exp   <= #1 exp_d;
			expS  <= #1 expS_d;
			mantP <= #1 mantP_d;
			zeA   <= #1 zeA_d;
			zeB   <= #1 zeB_d;
			sm_cs <= #1 sm_ns;
			enT   <= #1 pushin;
			en    <= #1 enT;
			p00   <= #1 p00_d;
			p01   <= #1 p01_d;
			p10   <= #1 p10_d;
			p11   <= #1 p11_d;
		end
	end

	always_comb begin
		expS_d  = expS;
		mantP_d = mantP;
		zeA_d   = zeA;
		zeB_d   = zeB;
		signX_d = signX;
		exp_d   = exp;
		sign_d  = sign;
		p00_d   = p00;
		p01_d   = p01;
		p10_d   = p10;
		p11_d   = p11;

		if(pushin) begin
			p00_d = A[2:0] * B[2:0];
			p01_d = A[2:0] * {1'b1, B[4:3]};
			p10_d = {1'b1, A[4:3]} * B[2:0];
			p11_d = {1'b1, A[4:3]} * {1'b1, B[4:3]};

			exp_d  = A[9:5] + B[9:5] - 5'b01111;
			sign_d = A[10] ^ B[10];

			zeA_d = (A[9:0] == 10'b0);
			zeB_d = (B[9:0] == 10'b0);
		end
		else begin
			en_d = 0;
		end
		mantP_d =               {p01, 3'b0} + {p00} +
				  {p11, 6'b0} + {p10, 3'b0} ;
		expS_d  = exp;
		signX_d = sign;
		en_d    = enT;
	end

    always_comb begin
 		Z_d        = 11'b0;
		pushout_d  = 1'b0;
		sm_ns      = sm_cs;

		case(sm_cs)
			RESET : begin
				Z_d        = 11'b0;
				pushout_d  = 1'b0;
				sm_ns      = MULT_SHIFT;
			end

			MULT_SHIFT : begin
				if(en) begin
					if (zeA || zeB) begin
						Z_d = 11'b0;
					end else begin
						if(mantP[11]==1'b1) begin
							Z_d[10]  = signX;
							Z_d[9:5] = (expS[4:0]+1);
							Z_d[4:0] = {mantP[10], mantP[9:6]};
							if ((expS[6] == 1)||((expS[5:0]+1)<EX_MIN)/*||((expS[5:0]+1)==EX_MIN && mantP[10:6]==5'b00000)*/) begin
								Z_d = 11'b0_00000_00000;
							end else if (((expS[5:0]+1)>EX_MAX)||(((expS[5:0]+1)==EX_MAX && mantP[10:6]>=5'b11000))) begin
								Z_d = {signX, 10'b11110_11000};
							end
						end
						else begin
							Z_d = {signX, expS[4:0], mantP[9:5]};
							if ((expS[6] == 1)||(expS[5:0]<EX_MIN)||(expS[5:0]==EX_MIN && mantP[9:5]==5'b00000)) begin
								Z_d = 11'b0_00000_00000;
							end else if ((expS[5:0]>EX_MAX)||((expS[5:0]==EX_MAX && mantP[9:5]>=5'b11000))) begin
								Z_d = {signX, 10'b11110_11000};
							end
						end
					end
					pushout_d = 1;
				end
			end
		endcase

    end

endmodule
