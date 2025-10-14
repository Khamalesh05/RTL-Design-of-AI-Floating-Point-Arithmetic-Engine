`include "fpce.sv"
`include "fpce_pkg.sv"

module fpeng
import fpce_pkg::*;
(
	input Rclk,
	input Rreset,
	input Rwrite,
	input Rxfr,
	input [11:0] Raddr,
	input [63:0] Rwdata,
	output reg [63:0] Rrdata,
	input RdevselX,

	input Sclk,
	input Sreset,
	output reg Srrequest,
	input Srack,
	output reg [47:0] Sraddr,
	input Srstrobe,
	input [351:0] Srdata,
	output reg Swrequest,
	input Swack,
	output reg [47:0] Swaddr,
	output reg [175:0] Swdata
);

	////////////////////////////////////////////
	//     Internal Signals Declarations      //
	////////////////////////////////////////////

	logic write;
	logic xfr;
	logic [11:0] addr;
	logic [63:0] wdata, Rrdata_d;
	logic devselX;
	logic rstart_d, rstart;
	logic srstart_d, srstart;

	Estore Estoreaddr, Estoreaddr_d;
	Efetlen Efetchlen, Efetchlen_d;
	Econt Econtrol, Econtrol_d;
	Efetch Efetchaddr, Efetchaddr_d;


	///////////////////////////////////
	//     R WRITE Transactions      //
	///////////////////////////////////

	always_ff @(posedge Rclk or posedge Rreset) begin
		if(Rreset) begin
			write      <= #1 0;
			xfr        <= #1 0;
			addr       <= #1 0;
			wdata      <= #1 0;
			Rrdata     <= #1 0;
			devselX    <= #1 0;
			Econtrol   <= #1 0;
			Efetchaddr <= #1 0;
			Efetchlen  <= #1 0;
			Estoreaddr <= #1 0;
		end
		else begin
			write      <= #1 Rwrite;
			xfr        <= #1 Rxfr;
			addr       <= #1 Raddr;
			wdata      <= #1 Rwdata;
			Rrdata     <= #1 Rrdata_d;
			devselX    <= #1 RdevselX;
			Econtrol   <= #1 Econtrol_d;
			Efetchaddr <= #1 Efetchaddr_d;
			Efetchlen  <= #1 Efetchlen_d;
			Estoreaddr <= #1 Estoreaddr_d;
		end
	end

	always_comb begin
		Econtrol_d   = Econtrol;
		Efetchaddr_d = Efetchaddr;
		Efetchlen_d  = Efetchlen;
		Estoreaddr_d = Estoreaddr;
		Econtrol_d.start = Econtrol.start&&!rstart;
		if(Rxfr&&Rwrite&&RdevselX) begin
			case(Raddr[11:0])
				Econtrol_offset   : begin
					Econtrol_d.fetch_priority = Rwdata[3:1];
					Econtrol_d.start = Rwdata[0];
				end
				Efetchaddr_offset : begin
					Efetchaddr_d.fetch_start_address = Rwdata[47:0];
				end
				Efetchlen_offset  : begin
					Efetchlen_d.numwords = Rwdata[15:0];
				end
				Estoreaddr_offset : begin
					Estoreaddr_d.store_start_address = Rwdata[47:0];
				end
			endcase
		end
	end


	///////////////////////////////////
	//      R READ Transactions      //
	///////////////////////////////////

	always_comb begin
		Rrdata_d = Rrdata;
		if(!Rwrite&&RdevselX) begin
			case(Raddr[11:0])
				Econtrol_offset   : Rrdata_d = Econtrol  ;
				Efetchaddr_offset : Rrdata_d = Efetchaddr;
				Efetchlen_offset  : Rrdata_d = Efetchlen ;
				Estoreaddr_offset : Rrdata_d = Estoreaddr;
			endcase
		end
	end


	////////////////////////////////////////////
	//          S READ Transaction            //
	////////////////////////////////////////////

	logic Srrequest_d;
	logic [47:0] Sraddr_d;
	logic [15:0] fetch_length, fetch_length_d;
	typedef enum {cidle, cwrst, cait1, cait2, cstart, cack} cenum;
	typedef enum {creq_s, cack_s, cstrobe_s, cfetchk_s} cenum_s;
	cenum   cstate, nstate;
	cenum_s cstate_s, nstate_s;
	int Scount, Scount_d;

	always_ff @(posedge Sclk or posedge Sreset) begin
		if(Sreset) begin
			Srrequest    <= #1 1'b0;
			srstart      <= #1 1'b1;
			Sraddr       <= #1 48'b0;
			fetch_length <= #1 16'b0;
			Scount       <= #1 0;
			cstate       <= #1 cidle;
			cstate_s     <= #1 cack_s;
		end
		else begin
			Srrequest    <= #1 Srrequest_d;
			srstart      <= #1 srstart_d;
			Sraddr       <= #1 Sraddr_d;
			fetch_length <= #1 fetch_length_d;
			Scount       <= #1 Scount_d;
			cstate       <= #1 nstate;
			cstate_s     <= #1 nstate_s;
		end
	end

	always_comb begin
		Srrequest_d = Srrequest;
		Sraddr_d = Sraddr;
		fetch_length_d = fetch_length;
		Scount_d = Scount;
		nstate = cstate;
		nstate_s = cstate_s;
		srstart_d = srstart;
		if(rstart) begin
			srstart_d = 1'b1;
		end
		case(cstate)
			cidle : begin
				Srrequest_d = 1'b0;
				Sraddr_d = 48'b0;
				fetch_length_d = 16'b0;
				Scount_d = 0;
				srstart_d = 1'b1;
				nstate = cstart;
				nstate_s = cack_s;
			end
			cstart : begin
				if(Econtrol.start&&srstart) begin
					Srrequest_d = 1'b1;
					srstart_d = 1'b0;
					Sraddr_d = Efetchaddr.fetch_start_address;
					fetch_length_d = Efetchlen_d.numwords-1;
					nstate = cack;
					nstate_s = cack_s;
				end
			end
			cack : begin
					case(cstate_s)
						creq_s: begin
							if(Econtrol.start) begin
								Srrequest_d = 1'b1;
								Sraddr_d = Sraddr;
								fetch_length_d = fetch_length;
								nstate_s = cack_s;
							end
						end
						cack_s:  begin
							if(Srack||Srstrobe) begin
								Scount_d = Scount+1;
								Sraddr_d = Sraddr+1;
								Srrequest_d = 1'b0;
								if(Scount==15) begin
									Scount_d = 0;
									nstate = cack;
									if(fetch_length>=1) begin
										fetch_length_d = fetch_length-1;
										nstate = cack;
										nstate_s = creq_s;
									end
									else if(fetch_length==0) begin
										nstate = cstart;
										nstate_s = cack_s;
									end
								end
							end
						end
						cfetchk_s: begin
							if(fetch_length>=1) begin
								fetch_length_d = fetch_length-1;
								nstate = cack;
								nstate_s = creq_s;
							end
							else if(fetch_length==0) begin
								nstate = cstart;
								nstate_s = cack_s;
							end
						end
					endcase
			end
			default : begin
				Srrequest_d = 1'b0;
				Sraddr_d = 48'b0;
				fetch_length_d = 16'b0;
				Scount_d = 0;
				nstate = cstart;
				nstate_s = cack_s;
			end
		endcase
	end

	////////////////////////////////////////////
	//         S WRITE Transaction            //
	////////////////////////////////////////////

	logic Swrequest_d;
	logic [15:0] wfetch_length, wfetch_length_d;
	logic [47 :0] Swaddr_d;
	logic [175:0] Swdatat_d;
	typedef enum logic[1:0] {cwidle, cwpushout, cwreq_s, cstore_s} cwenum;
	cwenum cwstate, nwstate;
	logic [175:0] Z_acc, Z_acc_d;
	logic pushout_acc, pushout_acc_d;

	always_ff @(posedge Sclk or posedge Sreset) begin
		if(Sreset) begin
			Swrequest     <= #1 1'b0;
			Swaddr        <= #1 48'b0;
			wfetch_length <= #1 0;
			rstart        <= #1 0;
			Swdata        <= #1 176'b0;
			cwstate       <= #1 cwidle;
		end
		else begin
			Swrequest     <= #1 Swrequest_d;
			wfetch_length <= #1 wfetch_length_d;
			Swaddr        <= #1 Swaddr_d;
			rstart        <= #1 rstart_d;
			Swdata        <= #1 Swdatat_d;
			cwstate       <= #1 nwstate;
		end
	end

	always_comb begin
		Swrequest_d = Swrequest;
		rstart_d = rstart;
		Swaddr_d = Swaddr;
		Swdatat_d = Swdata;
		nwstate = cwstate;
		wfetch_length_d = wfetch_length;
		case(cwstate)
			cwidle: begin
				Swrequest_d = 1'b0;
				Swaddr_d = 48'b0;
				Swdatat_d = 176'b0;
				rstart_d = 1'b0;
				nwstate = cwpushout;
				wfetch_length_d = wfetch_length;
			end
			cwpushout: begin
				if(pushout_acc) begin
					Swdatat_d = Z_acc;
					Swrequest_d = 1'b1;
					rstart_d = 1'b0;
					Swaddr_d = Estoreaddr.store_start_address;
					wfetch_length_d = Efetchlen.numwords-1;
					nwstate = cstore_s;
				end
			end
			cwreq_s: begin
				if(pushout_acc) begin
					Swdatat_d = Z_acc;
					Swrequest_d = 1'b1;
					Swaddr_d = Swaddr;
					wfetch_length_d = wfetch_length;
					nwstate = cstore_s;
					if(wfetch_length==0) begin
						rstart_d = 1'b1;
					end
				end
			end
			cstore_s: begin
				if(Swack) begin
					Swrequest_d = 1'b0;
					if(wfetch_length!=0)begin
						wfetch_length_d = wfetch_length - 1;
						Swaddr_d = Swaddr+1;
						Swrequest_d = 1'b0;
						Swdatat_d = 176'b0;
						nwstate = cwreq_s;
					end
					else if(wfetch_length==0) begin
						wfetch_length_d = 0;
						Swrequest_d = 1'b0;
						rstart_d = 1'b1;
						Swaddr_d = 48'b0;
						Swdatat_d = 176'b0;
						nwstate = cwidle;
					end
				end
			end
			default: begin
				Swrequest_d = 1'b0;
				rstart_d = 1'b0;
				Swaddr_d = 48'b0;
				Swdatat_d = 176'b0;
				nwstate = cwidle;
			end
		endcase
	end

	//assign Swdata = Swdata_temp1;


	////////////////////////////////////////////
	//       FPCE Signals Declarations        //
	////////////////////////////////////////////

	logic [10:0] Z_temp;
	logic pushout_temp;
	int count, count_d;

	fpce ce(Sclk, Sreset, Srdata[351:176], Srdata[175:0], Srstrobe, pushout_temp, Z_temp);

	always_ff @(posedge Sclk or posedge Sreset) begin
		if(Sreset) begin
			Z_acc       <= #1 0;
			pushout_acc <= #1 0;
			count       <= #1 0;
		end
		else begin
			Z_acc       <= #1 Z_acc_d;
			pushout_acc <= #1 pushout_acc_d;
			count       <= #1 count_d;
		end
	end

	always_comb begin
		Z_acc_d = 176'b0;
		pushout_acc_d = 1'b0;
		count_d = 0;
		if(pushout_temp) begin
			Z_acc_d = {Z_temp[10:0], Z_acc[175:11]};
			count_d = count+1;
			if(count==15) begin
				pushout_acc_d = 1'b1;
				count_d = 0;
			end
		end
	end


endmodule
