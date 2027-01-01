module x68k_video_clock (
    input refclk, mgmt_clk, reset_n,
    input [3:0] mode,
    input v60,
    input [19:0] ratio,                // {characters per line, pixels removed}, 0: native
    output clk_video,
    output reg ready = 0,
    output reg [3:0] active_mode = 0,
    output reg [19:0] active_ratio = 0
);
    wire [63:0] to_pll, from_pll;
    wire locked, waitrequest;
    wire [5:0] address;
    wire [31:0] data;
    wire write;
    pll_native pll_inst (.refclk(refclk), .rst(~reset_n),
        .outclk_0(clk_video), .locked(locked),
        .reconfig_to_pll(to_pll), .reconfig_from_pll(from_pll));
    pll_cfg reconfig (.mgmt_clk(mgmt_clk), .mgmt_reset(~reset_n),
        .mgmt_read(1'b0), .mgmt_readdata(),
        .mgmt_waitrequest(waitrequest), .mgmt_address(address),
        .mgmt_write(write), .mgmt_writedata(data),
        .reconfig_to_pll(to_pll), .reconfig_from_pll(from_pll));

    function automatic [1:0] family(input [3:0] m, input boost);
        if (m[1:0] == 3) family = 2'd2;
        else if (!m[2]) family = 2'd1;
        else family = boost ? 2'd3 : 2'd0;
    endfunction
    reg [24:0] candidate = 0, applied = 0;
    reg [5:0] quiet = 0;
    reg [1:0] target = 0;
    reg [2:0] state = 0;
    reg [11:0] settle = 0;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS", preserve *) reg [1:0] lock_sync = 0;
    reg valid = 0;
    localparam [2:0] IDLE=0, WRITE_M=1, WRITE_C=2, WRITE_K=3, START=4, GAP=5, SETTLE=6, CALC=7;
    wire [24:0] request = {v60, mode, ratio};
    assign write = state >= WRITE_M && state <= START;
    assign address = state == WRITE_M ? 6'd4 : state == WRITE_C ? 6'd5 :
                     state == WRITE_K ? 6'd7 : 6'd2;
    // native multiplier, integer and 32-bit fraction, for an output divider of 8 (16 at 15 kHz)
    function automatic [35:0] multiplier(input [1:0] f);
        case (f)
            0: multiplier = {4'd11, 32'd551123331};
            1: multiplier = {4'd12, 32'd1874158801};
            2: multiplier = {4'd8,  32'd240518169};
            3: multiplier = {4'd12, 32'd170864107};
        endcase
    endfunction
    function automatic [31:0] counter(input [4:0] n);
        counter = {14'd0, n[0], 1'b0, 4'd0, 4'((n + 1'd1) >> 1), 4'd0, n[4:1]};
    endfunction

    // multiplier * (pixels / native pixels): 12 steps to multiply, 48 to divide
    reg  [47:0] acc;
    reg  [35:0] mul;
    reg  [36:0] scaled;
    reg  [11:0] pixels, rem;
    reg   [6:0] step;
    wire  [8:0] chars = applied[19:11];
    wire [11:0] native = {chars, 3'd0};
    wire [12:0] trial = {rem, acc[47]};
    wire        fits = trial >= {1'b0, native};
    // the PLL wants a fraction between 0.05 and 0.95, and the VCO below 1500 MHz: if they are
    // not, the output divider and the multiplier go up by one, or down, together
    wire        by16 = target == 1;
    reg  [36:0] part, m_try;
    reg   [4:0] c_try;
    wire        slow = m_try[36:32] < 5'd15;
    wire        good = slow && m_try[31:24] >= 8'd13 && m_try[31:24] < 8'd243;
    reg  [36:0] m_final;
    reg   [4:0] c_final;
    reg         found;              // the first with a VCO slow enough, kept if none is good
    wire  [4:0] c_native = by16 ? 5'd16 : 5'd8;

    assign data = state == WRITE_M ? counter(m_final[36:32]) :
                  state == WRITE_C ? counter(c_final) :
                  state == WRITE_K ? m_final[31:0] : 32'd0;

    always @(posedge mgmt_clk) begin
        lock_sync <= {lock_sync[0], locked};
        if (!reset_n) begin
            ready <= 0;
            state <= IDLE;
            quiet <= 0;
            settle <= 0;
            candidate <= 0;
            applied <= 0;
            active_mode <= 0;
            active_ratio <= 0;
            valid <= 0;
            lock_sync <= 0;
        end else begin
            if (request != candidate) begin
                candidate <= request;
                quiet <= 0;
            end else if (!(&quiet)) quiet <= quiet + 1'b1;
            if (request != applied || !lock_sync[1]) ready <= 0;
            case (state)
                IDLE: if (&quiet && candidate == request && (!valid || request != applied)) begin
                    ready <= 0;
                    applied <= request;
                    active_mode <= mode;
                    active_ratio <= ratio;
                    target <= family(mode, v60);
                    valid <= 1;
                    step <= 0;
                    state <= CALC;
                end else if (valid && request == applied) begin
                    if (lock_sync[1]) ready <= 1;
                    else begin
                        settle <= 0;
                        state <= SETTLE;
                    end
                end
                CALC: begin
                    step <= step + 1'd1;
                    if (step == 0) begin
                        acc <= 0;
                        rem <= 0;
                        mul <= multiplier(target);
                        scaled <= multiplier(target);
                        pixels <= native - {applied[10], applied[10:0]};
                    end else if (step <= 12) begin
                        acc <= {acc[46:0], 1'b0} + (pixels[11] ? mul : 36'd0);
                        pixels <= {pixels[10:0], 1'b0};
                    end else if (step <= 60) begin
                        acc <= {acc[46:0], fits};
                        rem <= 12'(fits ? trial - native : trial);
                    end else if (step == 61) begin
                        if (|applied[19:0]) scaled <= acc[36:0];
                    end else if (step == 62) begin
                        part <= by16 ? scaled >> 4 : scaled >> 3;
                        m_try <= scaled;
                        c_try <= c_native;
                        m_final <= scaled;
                        c_final <= c_native;
                        found <= 0;
                        if (!(|applied[19:0])) state <= WRITE_M;
                    end else begin
                        if (good || (slow && !found)) begin
                            found <= 1;
                            m_final <= m_try;
                            c_final <= c_try;
                        end
                        if (good || step == 69) state <= WRITE_M;
                        m_try <= (step == 63) ? scaled + part : (step == 64) ? scaled - part : m_try - part;
                        c_try <= (step == 63) ? c_native + 1'd1 : (step == 64) ? c_native - 1'd1 : c_try - 1'd1;
                    end
                end
                WRITE_M, WRITE_C, WRITE_K, START:
                    if (!waitrequest) state <= state + 1'b1;
                GAP: begin
                    settle <= 0;
                    state <= SETTLE;
                end
                SETTLE: begin
                    if (waitrequest || !lock_sync[1]) settle <= 0;
                    else if (&settle) state <= IDLE;
                    else settle <= settle + 1'b1;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
