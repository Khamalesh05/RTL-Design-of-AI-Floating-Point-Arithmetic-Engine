module fpa (
    input  reg clk,
    input  reg reset,
    input  reg [10:0] A, B, C, D,
    input  reg pushin,
    output reg pushout,
    output reg [10:0] Z
);

    // Internal signals
    reg [4:0] expA, expB, expC, expD;
    reg [4:0] max_exp, max_exp1, max_exp2, max_exp3;
    reg [4:0] expA1, expB1, expC1, expD1;
    reg [4:0] expA2, expB2, expC2, expD2;
    reg [4:0] expA_d, expB_d, expC_d, expD_d, max_exp_d;
    reg [12:0] fracA, fracB, fracC, fracD;
    reg [12:0] fracA1, fracB1, fracC1, fracD1;
    reg [12:0] fracA2, fracB2, fracC2, fracD2;
    reg [12:0] fracA_d, fracB_d, fracC_d, fracD_d;
    reg signA, signB, signC, signD;
    reg signA1, signB1, signC1, signD1;
    reg signA2, signB2, signC2, signD2;
    reg signA_d, signB_d, signC_d, signD_d;
    reg [12:0] sum;
    reg [12:0] sum_d;
    reg [12:0] aligned_fracA, aligned_fracB, aligned_fracC, aligned_fracD;
    reg [12:0] aligned_fracA_d, aligned_fracB_d, aligned_fracC_d, aligned_fracD_d;
    reg [5:0] frac_result;
    reg [5:0] frac_result_d;
    reg [6:0] exp_result;
    reg [6:0] exp_result_d;
    reg sign_result;
    reg fsign_result;
    reg sign_result_d;
    reg [12:0] temp_sum;
    reg [12:0] temp_sum_d;
    reg [10:0] Z_d, temp_res;
	reg temp_pus;
	reg enable_d, enable, enable1, enable2, enable3, enable4, enable5;

    always_comb begin
		expA_d  = expA;
		expB_d  = expB;
		expC_d  = expC;
		expD_d  = expD;
		fracA_d = fracA;
		fracB_d = fracB;
		fracC_d = fracC;
		fracD_d = fracD;
		signA_d = signA;
		signB_d = signB;
		signC_d = signC;
		signD_d = signD;
		enable_d = 1'b0;
		if(pushin) begin
			expA_d = A[9:5];
			expB_d = B[9:5];
			expC_d = C[9:5];
			expD_d = D[9:5];
			fracA_d = {3'b000, 1'b1, A[4:0], 4'b0000};
			fracB_d = {3'b000, 1'b1, B[4:0], 4'b0000};
			fracC_d = {3'b000, 1'b1, C[4:0], 4'b0000};
			fracD_d = {3'b000, 1'b1, D[4:0], 4'b0000};
			signA_d = A[10];
			signB_d = B[10];
			signC_d = C[10];
			signD_d = D[10];
			enable_d = 1'b1;
		end
    end

    always_ff @(posedge clk or posedge reset) begin
		if(reset) begin
			expA  <= #1 0;
			expB  <= #1 0;
			expC  <= #1 0;
			expD  <= #1 0;
			fracA <= #1 0;
			fracB <= #1 0;
			fracC <= #1 0;
			fracD <= #1 0;
			signA <= #1 0;
			signB <= #1 0;
			signC <= #1 0;
			signD <= #1 0;
			enable<= #1 0;
		end
		else begin
			expA  <= #1 expA_d;
			expB  <= #1 expB_d;
			expC  <= #1 expC_d;
			expD  <= #1 expD_d;
			fracA <= #1 fracA_d;
			fracB <= #1 fracB_d;
			fracC <= #1 fracC_d;
			fracD <= #1 fracD_d;
			signA <= #1 signA_d;
			signB <= #1 signB_d;
			signC <= #1 signC_d;
			signD <= #1 signD_d;
			enable<= #1 enable_d;
		end
    end

    always_comb begin
        if (expA >= expB && expA >= expC && expA >= expD) begin
            max_exp_d = expA;
        end
		else if (expB >= expC && expB >= expD) begin
            max_exp_d = expB;
        end
		else if (expC >= expD) begin
            max_exp_d = expC;
        end
		else begin
            max_exp_d = expD;
        end
    end

	always_ff @(posedge clk or posedge reset) begin
		if(reset) begin
			max_exp  <= #1 0;
			enable1  <= #1 0;
			expA1    <= #1 0;
			expB1    <= #1 0;
			expC1    <= #1 0;
			expD1    <= #1 0;
			fracA1   <= #1 0;
			fracB1   <= #1 0;
			fracC1   <= #1 0;
			fracD1   <= #1 0;
			signA1   <= #1 0;
			signB1   <= #1 0;
			signC1   <= #1 0;
			signD1   <= #1 0;
		end
		else begin
			max_exp  <= #1 max_exp_d;
			enable1  <= #1 enable;
			expA1    <= #1 expA;
			expB1    <= #1 expB;
			expC1    <= #1 expC;
			expD1    <= #1 expD;
			fracA1   <= #1 fracA;
			fracB1   <= #1 fracB;
			fracC1   <= #1 fracC;
			fracD1   <= #1 fracD;
			signA1   <= #1 signA;
			signB1   <= #1 signB;
			signC1   <= #1 signC;
			signD1   <= #1 signD;
		end
    end

    always_comb begin
        aligned_fracA_d = fracA1 >> (max_exp - expA1);
        aligned_fracB_d = fracB1 >> (max_exp - expB1);
        aligned_fracC_d = fracC1 >> (max_exp - expC1);
        aligned_fracD_d = fracD1 >> (max_exp - expD1);
    end

	always_ff @(posedge clk or posedge reset) begin
		if(reset) begin
			max_exp1  <= #1 0;
			aligned_fracA <= #1 0;
			aligned_fracB <= #1 0;
			aligned_fracC <= #1 0;
			aligned_fracD <= #1 0;
			enable2 <= #1 0;
			expA2  <= #1 0;
			expB2  <= #1 0;
			expC2  <= #1 0;
			expD2  <= #1 0;
			fracA2 <= #1 0;
			fracB2 <= #1 0;
			fracC2 <= #1 0;
			fracD2 <= #1 0;
			signA2 <= #1 0;
			signB2 <= #1 0;
			signC2 <= #1 0;
			signD2 <= #1 0;
		end
		else begin
			max_exp1  <= #1 max_exp;
			aligned_fracA <= #1 aligned_fracA_d;
			aligned_fracB <= #1 aligned_fracB_d;
			aligned_fracC <= #1 aligned_fracC_d;
			aligned_fracD <= #1 aligned_fracD_d;
			enable2 <= #1 enable1;
			expA2  <= #1 expA1;
			expB2  <= #1 expB1;
			expC2  <= #1 expC1;
			expD2  <= #1 expD1;
			fracA2 <= #1 fracA1;
			fracB2 <= #1 fracB1;
			fracC2 <= #1 fracC1;
			fracD2 <= #1 fracD1;
			signA2 <= #1 signA1;
			signB2 <= #1 signB1;
			signC2 <= #1 signC1;
			signD2 <= #1 signD1;
		end
    end

    always_comb begin
        temp_sum_d = {signA2 ? -aligned_fracA : aligned_fracA} +
                     {signB2 ? -aligned_fracB : aligned_fracB} +
                     {signC2 ? -aligned_fracC : aligned_fracC} +
                     {signD2 ? -aligned_fracD : aligned_fracD};
    end

	always_ff @(posedge clk or posedge reset) begin
		if(reset) begin
			max_exp2  <= #1 0;
			temp_sum <= #1 0;
			enable3 <= #1 0;
		end
		else begin
			max_exp2  <= #1 max_exp1;
			temp_sum <= #1 temp_sum_d;
			enable3 <= #1 enable2;
		end
    end

    always_comb begin
        if (temp_sum[12] == 1'b1) begin
            sum_d = -temp_sum;
            sign_result_d = 1'b1;
        end
		else begin
            sum_d = temp_sum;
            sign_result_d = 1'b0;
        end
    end

	always_ff @(posedge clk or posedge reset) begin
		if(reset) begin
			max_exp3  <= #1 0;
			sum <= #1 0;
			sign_result <= #1 0;
			enable4 <= #1 0;
		end
		else begin
			max_exp3  <= #1 max_exp2;
			sum <= #1 sum_d;
			sign_result <= #1 sign_result_d;
			enable4 <= #1 enable3;
		end
    end

	always_comb begin
        if (sum[11] == 1'b1) begin
            frac_result_d = sum[10:6];
            exp_result_d = max_exp3+2;
        end
		else if (sum[10] == 1'b1) begin
            frac_result_d = sum[9:5];
            exp_result_d = max_exp3+1;
        end
		else if (sum[9] == 1'b1) begin
            frac_result_d = sum[8:4];
            exp_result_d = max_exp3;
        end
		else if (sum[8] == 1'b1) begin
            frac_result_d = sum[7:3];
            exp_result_d = max_exp3-1;
        end
		else if (sum[7] == 1'b1) begin
            frac_result_d = sum[6:2];
            exp_result_d = max_exp3-2;
        end
		else if (sum[6] == 1'b1) begin
            frac_result_d = sum[5:1];
            exp_result_d = max_exp3-3;
        end
		else if (sum[5] == 1'b1) begin
            frac_result_d = sum[4:0];
            exp_result_d = max_exp3-4;
        end
		else if (sum[4] == 1'b1) begin
            frac_result_d = {sum[3:0], 1'b0};
            exp_result_d = max_exp3-5;
        end
		else if (sum[3] == 1'b1) begin
            frac_result_d = {sum[2:0], 2'b00};
            exp_result_d = max_exp3-6;
        end
		else if (sum[2] == 1'b1) begin
            frac_result_d = {sum[1:0], 3'b000};
            exp_result_d = max_exp3-7;
        end
		else if (sum[1] == 1'b1) begin
            frac_result_d = {sum[0], 4'b0000};
            exp_result_d = max_exp3-8;
        end
		else if (sum[0] == 1'b1) begin
            frac_result_d = {5'b00000};
            exp_result_d = max_exp3-9;
        end
		else begin
            frac_result_d = 0;
            exp_result_d = 0;
        end
	end

	always_ff @(posedge clk or posedge reset) begin
		if(reset) begin
			frac_result <= #1 0;
			exp_result <= #1 0;
			fsign_result <= #1 0;
			enable5 <= #1 0;
		end
		else begin
			frac_result <= #1 frac_result_d;
			exp_result <= #1 exp_result_d;
			fsign_result <= #1 sign_result;
			enable5 <= #1 enable4;
		end
    end

    always_comb begin
		if(enable5) begin
			if ((exp_result[6] == 1)||(exp_result[5:0]<5'b00010)||(exp_result[4:0]==5'b00010 && frac_result[4:0]==5'b00000)) begin
				Z_d = 11'b0_00000_00000;
			end else if ((exp_result[5:0]>5'b11110)||((exp_result[5:0]==5'b11110 && frac_result[4:0]>=5'b11000))) begin
				Z_d = {fsign_result, 10'b11110_11000};
			end else begin
				Z_d = {fsign_result, exp_result[4:0], frac_result[4:0]};
			end
			temp_pus = 1'b1;
		end
		else begin
			temp_pus = 1'b0;
			Z_d = 11'b0;
		end
    end

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            pushout <= #1 0;
            Z <= #1 0;
        end else begin
			pushout <= #1 temp_pus;
			Z <= #1 Z_d;
        end
    end

endmodule
