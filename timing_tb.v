// timing_tb.v
// Testbench to generate GTKWave timing diagram for iCE40HX1K Piano FPGA
// Demonstrates: Clock, Encoder inputs, debounce, note switching, audio output
// Target: 12 MHz system clock on iCE40HX1K

`timescale 1ns / 1ps

module timing_tb;

    // ---------------------------------------------------------------
    // Clock: 12 MHz => period = 83.333 ns
    // ---------------------------------------------------------------
    parameter CLK_PERIOD = 83;   // ~83 ns for 12 MHz

    reg clk        = 0;
    reg enc_sw     = 1; // active-low, idle = 1
    reg enc_ch_a   = 0;
    reg enc_ch_b   = 0;

    wire audio_l;
    wire audio_r;

    // ---------------------------------------------------------------
    // DUT instantiation
    // ---------------------------------------------------------------
    main dut (
        .clk      (clk),
        .enc_sw   (enc_sw),
        .enc_ch_a (enc_ch_a),
        .enc_ch_b (enc_ch_b),
        .audio_l  (audio_l),
        .audio_r  (audio_r)
    );

    // ---------------------------------------------------------------
    // Clock generation
    // ---------------------------------------------------------------
    always #(CLK_PERIOD/2) clk = ~clk;

    // ---------------------------------------------------------------
    // VCD dump
    // ---------------------------------------------------------------
    initial begin
        $dumpfile("piano_timing.vcd");
        $dumpvars(0, timing_tb);
    end

    // ---------------------------------------------------------------
    // Task: simulate one quadrature step (clockwise = increase note)
    // ---------------------------------------------------------------
    task encoder_cw_step;
        integer i;
        begin
            // CW: A leads B → A rises first, then B rises; A falls, then B falls
            enc_ch_b = 0; enc_ch_a = 0;
            repeat(10) @(posedge clk);
            enc_ch_a = 1;           // A rises
            repeat(4) @(posedge clk);
            enc_ch_b = 1;           // B rises
            repeat(4) @(posedge clk);
            enc_ch_a = 0;           // A falls
            repeat(4) @(posedge clk);
            enc_ch_b = 0;           // B falls
            repeat(10) @(posedge clk);
        end
    endtask

    // ---------------------------------------------------------------
    // Task: simulate one quadrature step (counter-clockwise)
    // ---------------------------------------------------------------
    task encoder_ccw_step;
        begin
            // CCW: B leads A
            enc_ch_a = 0; enc_ch_b = 0;
            repeat(10) @(posedge clk);
            enc_ch_b = 1;
            repeat(4) @(posedge clk);
            enc_ch_a = 1;
            repeat(4) @(posedge clk);
            enc_ch_b = 0;
            repeat(4) @(posedge clk);
            enc_ch_a = 0;
            repeat(10) @(posedge clk);
        end
    endtask

    // ---------------------------------------------------------------
    // Stimulus: show note transitions and audio output
    // ---------------------------------------------------------------
    integer k;

    initial begin
        // --- Phase 0: Idle / reset state ---
        enc_sw   = 1;
        enc_ch_a = 0;
        enc_ch_b = 0;
        repeat(30) @(posedge clk);

        // --- Phase 1: Rotate encoder CW 3 steps (G4 -> A4 -> Bb4 -> B4) ---
        // Each CW step increments note_index
        encoder_cw_step;
        repeat(5) @(posedge clk);
        encoder_cw_step;
        repeat(5) @(posedge clk);
        encoder_cw_step;
        repeat(20) @(posedge clk);

        // --- Phase 2: Press encoder button (enc_sw = 0 → play B4) ---
        enc_sw = 0;
        // Let B4 oscillator run for ~300 audio cycles visible in VCD
        // B4 period = 12149 clock ticks → too long; we'll rely on
        // the VCD to show the first few toggles. Simulate ~60k clocks.
        repeat(60000) @(posedge clk);

        // --- Phase 3: Release button (silence) ---
        enc_sw = 1;
        repeat(50) @(posedge clk);

        // --- Phase 4: Rotate CCW 1 step (B4 -> Bb4) ---
        encoder_ccw_step;
        repeat(20) @(posedge clk);

        // --- Phase 5: Press button again (play Bb4 / AS_4) ---
        enc_sw = 0;
        repeat(60000) @(posedge clk);

        // --- Phase 6: Release ---
        enc_sw = 1;
        repeat(50) @(posedge clk);

        // --- Phase 7: Rotate CW quickly (3 steps) then play C5 ---
        encoder_cw_step;
        encoder_cw_step;
        encoder_cw_step;
        repeat(10) @(posedge clk);
        enc_sw = 0;
        repeat(80000) @(posedge clk);
        enc_sw = 1;
        repeat(30) @(posedge clk);

        $finish;
    end

endmodule
