//------------------------------------------------------------------------------
// btn_debounce.sv                                  OWNER: Person B (Player/Control)
//
// Synchronizes a raw push-button into the clock domain (2 flip-flops) and then
// only lets the output change after the input has been stable for 2^CNT_BITS
// clock cycles.  With a 40 MHz pixel clock, CNT_BITS = 19 gives ~13 ms.
//------------------------------------------------------------------------------
module btn_debounce #(
    parameter int CNT_BITS = 19
) (
    input  logic clk,
    input  logic btn_in,     // raw button from the board
    output logic btn_out     // clean, debounced level
);

    logic                s0 = 1'b0, s1 = 1'b0;   // synchronizer
    logic                state = 1'b0;           // current debounced value
    logic [CNT_BITS-1:0] cnt = '0;

    always_ff @(posedge clk) begin
        s0 <= btn_in;
        s1 <= s0;

        if (s1 == state) begin
            cnt <= '0;                       // input agrees with output: reset timer
        end
        else begin
            cnt <= cnt + 1'b1;               // input is different: time how long
            if (&cnt) state <= s1;           // stable long enough -> accept it
        end
    end

    assign btn_out = state;

endmodule
