`timescale 1ns / 1ps

module main(
    input clk,          // 12 MHz clock
    input enc_sw,       // Encoder switch (active-low)
    input enc_ch_a,     // Encoder Channel A
    input enc_ch_b,     // Encoder Channel B
    
    output reg audio_l, // Left "aux" port
    output reg audio_r  // Right "aux" port
);

    // Note frequencies (12MHz / (2 * Frequency))
    localparam G_4  = 15306;
    localparam A_4  = 13636;
    localparam AS_4 = 12870;
    localparam B_4  = 12149;
    localparam C_5  = 11468;
    localparam D_5  = 10216;
    localparam E_5  = 9101;
    localparam F_5  = 8591;
    localparam G_5  = 7653;
    localparam A_5  = 6818;
    localparam AS_5 = 6436;
    localparam B_5  = 6074;
    localparam C_6  = 5733;

    
    // ROM to store your specific 13-note sequence
    reg [31:0] note_periods [0:12];
    initial begin
        note_periods[ 0] = G_4;
        note_periods[ 1] = A_4;
        note_periods[ 2] = AS_4;
        note_periods[ 3] = B_4;
        note_periods[ 4] = C_5;
        note_periods[ 5] = D_5;
        note_periods[ 6] = E_5;
        note_periods[ 7] = F_5;
        note_periods[ 8] = G_5;
        note_periods[ 9] = A_5;
        note_periods[10] = AS_5;
        note_periods[11] = B_5;
        note_periods[12] = C_6;
    end

    // --- State Registers ---
    reg [31:0] counter;
    reg [31:0] current_note_period;
    reg playing;

    // --- Encoder Logic ---
    reg [3:0] note_index = 0; // Start at G4 (index 0)
    
    reg [3:0] enc_a_buf;
    reg [3:0] enc_b_buf;
    reg enc_a_debounced;
    reg enc_b_debounced;
    reg enc_a_last; 

    always @(posedge clk) begin
        // 1. Debounce
        enc_a_buf <= {enc_a_buf[2:0], enc_ch_a};
        enc_b_buf <= {enc_b_buf[2:0], enc_ch_b};
        
        // Check A buffer
        if (enc_a_buf == 4'b1111) enc_a_debounced <= 1;
        else if (enc_a_buf == 4'b0000) enc_a_debounced <= 0;
        
        // Check B buffer - *** THIS IS THE BUG FIX ***
        if (enc_b_buf == 4'b1111) enc_b_debounced <= 1;     // <-- Was enc_a_debounced
        else if (enc_b_buf == 4'b0000) enc_b_debounced <= 0; // <-- Was enc_a_debounced

        // 2. Store last state
        enc_a_last <= enc_a_debounced;

        // 3. Quadrature decoding
        if (enc_a_debounced == 1 && enc_a_last == 0) begin
            
            // *** This is the ORIGINAL (un-swapped) logic ***
            // The bug was the real problem, so this should now be correct.
            
            if (enc_b_debounced == 0) begin
                // A leads B (Clockwise) -> Increase index -> Higher Pitch
                if (note_index < 12) note_index <= note_index + 1;
                else note_index <= 0; // Wrap around
            end else begin
                // B leads A (Counter-Clockwise) -> Decrease index -> Lower Pitch
                if (note_index > 0) note_index <= note_index - 1;
                else note_index <= 12; // Wrap around
            end
        end
    end
    
    // --- Note Selection Logic ---
    always @(posedge clk) begin
        if (enc_sw == 0) begin // If encoder button is pressed
            current_note_period <= note_periods[note_index]; 
            playing <= 1;
        end
        else begin                  
            playing <= 0; // Silence
            current_note_period <= 0; 
        end
    end
    
    // --- Oscillator ---
    always @(posedge clk) begin
        if (playing) begin
            counter <= counter + 1;
            if (current_note_period > 0 && counter >= current_note_period) begin
                counter <= 0;
                audio_l <= ~audio_l;
                audio_r <= ~audio_r;
            end
        end else begin
            audio_l <= 0; 
            audio_r <= 0;
            counter <= 0;
        end
    end
    
endmodule