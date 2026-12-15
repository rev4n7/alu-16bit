module alu16( input [15:0] a,b, 
              input [6:0] select,
              output [15:0] sum, diff, and_out, xor_out, shifta,shiftb,
              output reg [1:0] comp,
              output add_ovf, sub_ovf);

              assign and_out = ( select[3] == 1) ? (a & b) : 16'd0 ;
              assign xor_out = ( select[2] == 1) ? (a ^ b) : 16'd0 ;
            
              assign shifta  = ( select[1] == 1) ? (a << 1) : 16'd0 ;
              assign shiftb  = ( select[0] == 1) ? (b << 1) : 16'd0 ;
              
              wire [15:0] a1;
              wire [15:0] b1;
              
              assign a1 = a & {16{select[6]}};
              assign b1 = b & {16{select[6]}};

              assign sum = a1+b1;

              wire [15:0] a2;
              wire [15:0] b2;
              
              assign a2 = a & {16{(select[5] | select[4])}};
              assign b2 = b & {16{(select[5] | select[4])}};
              wire [15:0] differ;
              assign differ = a2-b2;

              assign diff = (select[5] == 1) ? differ : 16'd0;  
              reg overflow;
               
              always@(*) begin
                overflow = (a2[15] ^ b2[15]) & (differ[15] ^ a2[15]);
                if ( (select[4] ==1) & (differ == 0))
                    comp = 2'b11;

                else if ((select[4] ==1) & ( differ[15] ^ overflow )) begin

                    comp = 2'b01;
                end

                else if (select[4] ==1) begin
                    comp = 2'b10;
                end
                 

                else begin
                    comp = 2'b00;
                end    
                    

              end


              assign add_ovf =  (!(a1[15] ^ b1[15])) & (sum[15] ^ a1[15]);
              assign sub_ovf = (select[5] == 1) ? overflow:0;



              

              



            



endmodule
