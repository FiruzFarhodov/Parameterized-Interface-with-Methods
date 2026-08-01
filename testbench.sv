interface mem #(
  parameter DATAWIDTH  = 8,
  parameter SETUP_TIME = 1ns,
  parameter HOLD_TIME  = 1ns
  )(input logic clk);
  
  logic [DATAWIDTH-1:0] current_data;
  logic direction; // 0 = read ; 1 = write;
  logic err_inject;
  
  
  clocking cb @(posedge clk);
    default input #SETUP_TIME output #HOLD_TIME;
    output direction, err_inject;
    inout  current_data;
  endclocking
  
  task read(output logic [DATAWIDTH-1:0] data_out);
    @(posedge clk) begin
      direction  <= 0;
      data_out   = current_data;
    end
      endtask
  
  task write(input logic [DATAWIDTH-1:0] data, logic inject_err);
    @(posedge clk) begin
      direction    <= 1;
      err_inject   <= inject_err;
      
      if(inject_err) begin
        current_data <= ~ data;
        $display("[MEM INTERFACE] ERROR INJECTED: Wrote corrupted data %d instead of %d", ~data, data);
      end 
      else begin
        current_data <= data;
      end
    end
      endtask 
  
  function void display();
    // depending on direction (1 = write , 0 = read) the display will differ
    if(direction) begin
      $display("New Value: %d", current_data);
      end 
      else begin
        $display("Current Value: %d", current_data);
      end
  endfunction
  
  // will print out at the start since the value of current data is x
  property p_data_valid;
    @(posedge clk) !$isunknown(current_data);
  endproperty
  
  a_data_valid: assert property (p_data_valid) 
    else 
      $error("ERROR IN DATA");
   
endinterface

module tb;
  logic clk;
  localparam int SIZE = 8;
  int d;
  always #1 clk = ~clk;
  
  mem #(.DATAWIDTH(SIZE)) u1 (.clk(clk));
  
  initial begin
    clk = 0;
    
    #1
    $display("Before start");  
    u1.write(8'd33,0);
    #2
    u1.display();
    #2
    u1.read(d);
    #2
    u1.display();
    #2
    u1.write(8'd35,1); // will print inverse since error in injection
    #2
    u1.display();
    #2
    $display("Finish");
    #100
    $finish;
  end
endmodule
    
    
    /*
    ERROR IN DATA
	New Value:  33
	Current Value:  33
	[MEM INTERFACE] ERROR INJECTED: Wrote corrupted data 220 instead of  35
	New Value: 220
	Finish
    */
