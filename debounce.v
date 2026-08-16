// debounce.v
// Module to debounce a single active-low button input,
// generating a clean, single-cycle pulse on button release.

module debounce (
    input wire clk,         // System clock
    input wire reset_n,     // Active-low asynchronous reset
    input wire button_in,   // Active-low raw button input (e.g., btn1_n)
    output wire button_out  // Single-cycle pulse on button release (Active High)
);

// We need a wide counter for a long debounce period. ~10ms is standard.
// 12MHz * 10ms = 120,000 cycles. Use 18 bits.
localparam DEBOUNCE_MAX = 18'd120000; 
reg [17:0] count = 18'd0;

// Shift register to capture button history (3 stages)
reg [2:0] state_reg = 3'b111; // 111 is the idle state (active low input)

// Internal signals to track transitions
wire button_released;  // True when button changes from pressed to released

// --- Debounce Logic ---
always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        state_reg <= 3'b111;
        count <= 18'd0;
    end else begin
        if (count == DEBOUNCE_MAX) begin
            count <= 18'd0;
            // Shift in the new input
            state_reg <= {state_reg[1:0], button_in};
        end else begin
            count <= count + 1;
        end
    end
end

// --- Edge Detection ---
// button_released: Button just transitioned from stable low (0xx) to stable high (1xx)
// This generates the output pulse
assign button_released = (state_reg[2:1] == 2'b01); // 0 (stably pressed) -> 1 (starting release)

// The output pulse is triggered when the button releases
assign button_out = button_released;

endmodule
