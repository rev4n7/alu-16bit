module tb_alu16;
        reg [15:0] a,b;
        reg [6:0] select;
        wire [15:0] sum, diff , and_out , xor_out, shifta,shiftb;
        wire [1:0] comp;
        wire add_ovf, sub_ovf;
        reg [15:0] exp_and;
        reg [15:0] exp_sha;
        reg [15:0] exp_shb;
        reg [15:0] exp_xor;
        reg [15:0] exp_sum;
        reg [15:0] exp_diff;
        reg [1:0] exp_comp;
        integer errors;


        task check16;
             input [15:0] got;
             input [15:0] exp;          
             input [8*10:1] name;      
             begin
                if (got !== exp) begin
                        $display("FAIL: got = %h, expected %h, name = %s", got, exp, name );
                        errors = errors + 1;
                end

                else 
                        $display("pass %s",name);
        
             end
endtask

        alu16 dut (
    .a(a),
    .b(b),
    .select(select),
    .sum(sum),
    .diff(diff),
    .and_out(and_out),
    .xor_out(xor_out),
    .shifta(shifta),
    .shiftb(shiftb),
    .comp(comp),
    .add_ovf(add_ovf),
    .sub_ovf(sub_ovf)
);

        initial begin
                $dumpfile("dump.vcd");
                $dumpvars(0, tb_alu16);
                a = 16'd5;
                b = 16'd2;
                select = 7'b1111111;
                errors = 0;

                
                #10;
                exp_and = select[3] ? (a & b) : 16'h0000;
                exp_sha = select[1] ? (a << 1) : 16'h0000;
                exp_shb = select[0] ? (b << 1) : 16'h0000;
                exp_xor = select[2] ? (a ^ b) : 16'h0000;
                exp_sum = select[6] ? (a + b) : 16'h0000;
                exp_diff = select[5] ? (a - b) : 16'h0000;
                if (($signed(a) < $signed(b)) & (select[4] == 1) ) begin
                        exp_comp = 2'b01;
                        
                end

                else if (($signed(a) > $signed(b)) & (select[4] == 1) ) begin
                        exp_comp = 2'b10;        
                end
                else if (($signed(a) == $signed(b)) & (select[4] == 1) ) begin
                        exp_comp = 2'b11;        
                end
                else begin
                        exp_comp = 2'b00;
                end



                check16(and_out, exp_and, "and_out");
                check16(xor_out, exp_xor, "xor_out");
                check16(shifta,  exp_sha, "shifta");
                check16(shiftb,  exp_shb, "shiftb");
                check16(sum,  exp_sum,  "sum");
                check16(diff, exp_diff, "diff");
                check16(comp, exp_comp, "comp");
  



                
            

            $display("Done: %0d errors", errors);    

            $finish;

        end


        


endmodule

