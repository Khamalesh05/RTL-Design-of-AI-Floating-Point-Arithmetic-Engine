package fpce_pkg;

	parameter int BlockAW = 12;

	// Typedefs for registers
	typedef struct packed{
		logic [63:4]  reserved;
		logic [3 :1]  fetch_priority;
		logic         start;
	} Econt;

	typedef struct packed{
		logic [63:48]  reserved;
		logic [47:0 ]  fetch_start_address;
	} Efetch;

	typedef struct packed{
		logic [63:16]  reserved;
		logic [15:0 ]  numwords;
	} Efetlen;

	typedef struct packed{
		logic [63:48]  reserved;
		logic [47:0 ]  store_start_address;
	} Estore;

	// Register offsets
	parameter logic [BlockAW-1:0] Econtrol_offset   = 12'h000;
	parameter logic [BlockAW-1:0] Efetchaddr_offset = 12'h008;
	parameter logic [BlockAW-1:0] Efetchlen_offset  = 12'h010;
	parameter logic [BlockAW-1:0] Estoreaddr_offset = 12'h018;


endpackage
