library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.puzzle_pkg.all;

entity puzzle_fsm is
  generic (
    PASSWORD  : nibble_array(0 to 3) := (x"2", x"0", x"2", x"6");
    MAX_TRIES : positive := 3;        
    MAX_HINTS : natural  := 2;        
    TIME_TENS : natural  := 9;        
    TIME_ONES : natural  := 9;
    P2_ROUNDS : positive := 3;        
    MSG_TICKS : positive := 4         
  );
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    tick_1hz  : in  std_logic;        
    tick_fast : in  std_logic;        
    sw        : in  std_logic_vector(3 downto 0);
    btn_enter : in  std_logic;        
    btn_hint  : in  std_logic;        
    btn_start : in  std_logic;        
    btn_view  : in  std_logic;        
    rnd       : in  std_logic_vector(7 downto 0);
    char1     : out char_t;           
    char0     : out char_t;           
    led       : out std_logic_vector(3 downto 0);
    rgb       : out std_logic_vector(2 downto 0);  
    stage     : out unsigned(1 downto 0);
    win       : out std_logic;
    lose      : out std_logic;
    rem_tens  : out unsigned(3 downto 0);  
    rem_ones  : out unsigned(3 downto 0);
    active    : out std_logic              
  );
end entity;

architecture rtl of puzzle_fsm is
  type state_t is (S_IDLE, S_P1, S_P2, S_P3_SHOW, S_P3_IN, S_MSG, S_WIN, S_LOSE);
  signal state     : state_t := S_IDLE;
  signal ret_state : state_t := S_IDLE;     

  -- register game
  signal t_tens, t_ones : unsigned(3 downto 0) := (others => '0');  
  signal tries   : natural range 0 to MAX_TRIES := MAX_TRIES;
  signal hints   : natural range 0 to MAX_HINTS := MAX_HINTS;
  signal stage_r : unsigned(1 downto 0) := "00";

  -- puzzle 1
  signal idx     : natural range 0 to 3 := 0;
  signal entered : nibble_array(0 to 2) := (others => (others => '0'));
  -- puzzle 2
  signal target  : unsigned(3 downto 0) := (others => '0');
  signal round   : natural range 0 to P2_ROUNDS := 0;
  -- puzzle 3
  signal seq     : std_logic_vector(7 downto 0) := (others => '0'); 
  signal step    : natural range 0 to 3 := 0;
  signal led_on  : std_logic := '0';

  -- pesan sementara
  signal msg_cnt : natural range 0 to MSG_TICKS := 0;
  signal msg1    : char_t := CH_BLANK;
  signal msg0    : char_t := CH_BLANK;
  signal msg_err : std_logic := '0';

  signal blink   : std_logic := '0';
  signal playing : std_logic;

  function onehot(v : std_logic_vector(1 downto 0)) return std_logic_vector is
  begin
    case v is
      when "00"   => return "0001";
      when "01"   => return "0010";
      when "10"   => return "0100";
      when others => return "1000";
    end case;
  end function;

  function seq_led(s : std_logic_vector(7 downto 0); i : natural) return std_logic_vector is
  begin
    case i is
      when 0      => return onehot(s(1 downto 0));
      when 1      => return onehot(s(3 downto 2));
      when 2      => return onehot(s(5 downto 4));
      when others => return onehot(s(7 downto 6));
    end case;
  end function;

  function lives_bar(n : natural) return std_logic_vector is
    variable v : std_logic_vector(3 downto 0) := (others => '0');
  begin
    for i in 0 to 3 loop
      if i < n then
        v(i) := '1';
      end if;
    end loop;
    return v;
  end function;
begin
  playing <= '0' when state = S_IDLE or state = S_WIN or state = S_LOSE else '1';

  main : process(clk)
    procedure go_msg(c1, c0 : char_t; err : std_logic; nxt : state_t) is
    begin
      msg1      <= c1;
      msg0      <= c0;
      msg_err   <= err;
      msg_cnt   <= MSG_TICKS - 1;
      ret_state <= nxt;
      state     <= S_MSG;
    end procedure;

    procedure fail(nxt : state_t) is
    begin
      if tries <= 1 then
        tries <= 0;
        state <= S_LOSE;
      else
        tries <= tries - 1;
        go_msg(hex_ch(14), CH_R, '1', nxt);      
      end if;
    end procedure;

    procedure penalty is
    begin
      if t_tens > 0 then
        t_tens <= t_tens - 1;
      else
        t_tens <= (others => '0');
        t_ones <= (others => '0');
      end if;
    end procedure;
  begin
    if rising_edge(clk) then
      if tick_fast = '1' then
        blink <= not blink;
      end if;

      if rst = '1' then
        state   <= S_IDLE;
        stage_r <= "00";
        tries   <= MAX_TRIES;
        hints   <= MAX_HINTS;
        idx     <= 0;
        step    <= 0;
        led_on  <= '0';
        t_tens  <= to_unsigned(TIME_TENS, 4);
        t_ones  <= to_unsigned(TIME_ONES, 4);

      elsif btn_start = '1' then
        t_tens  <= to_unsigned(TIME_TENS, 4);
        t_ones  <= to_unsigned(TIME_ONES, 4);
        tries   <= MAX_TRIES;
        hints   <= MAX_HINTS;
        idx     <= 0;
        stage_r <= "01";
        go_msg(CH_P, hex_ch(1), '0', S_P1);       

      else
        case state is
          when S_IDLE =>
            null;

          -- ============ PUZZLE 1 : PASSWORD ============
          when S_P1 =>
            if btn_enter = '1' then
              if idx < 3 then
                entered(idx) <= sw;
                idx          <= idx + 1;
              else
                idx <= 0;
                if entered(0) = PASSWORD(0) and entered(1) = PASSWORD(1) and
                   entered(2) = PASSWORD(2) and sw = PASSWORD(3) then
                  stage_r <= "10";
                  round   <= 0;
                  target  <= unsigned(rnd(3 downto 0));
                  go_msg(CH_P, hex_ch(2), '0', S_P2);   
                else
                  fail(S_P1);
                end if;
              end if;
            elsif btn_hint = '1' then
              if hints > 0 then
                hints <= hints - 1;
                penalty;
                go_msg(CH_H, hex_ch(PASSWORD(idx)), '0', S_P1);  
              else
                go_msg(CH_H, CH_DASH, '1', S_P1);               
              end if;
            end if;

          -- ============ PUZZLE 2 : DESIMAL -> BINER ============
          when S_P2 =>
            if btn_enter = '1' then
              if unsigned(sw) = target then
                if round = P2_ROUNDS - 1 then
                  stage_r <= "11";
                  seq     <= rnd;
                  step    <= 0;
                  led_on  <= '1';
                  go_msg(CH_P, hex_ch(3), '0', S_P3_SHOW);  -- "P3"
                else
                  round <= round + 1;
                  if unsigned(rnd(3 downto 0)) = target then
                    target <= target + 7;
                  else
                    target <= unsigned(rnd(3 downto 0));
                  end if;
                end if;
              else
                fail(S_P2);
              end if;
            elsif btn_hint = '1' then
              if hints > 0 then
                hints <= hints - 1;
                penalty;
                go_msg(CH_H, hex_ch(target), '0', S_P2);   
              else
                go_msg(CH_H, CH_DASH, '1', S_P2);
              end if;
            end if;

          -- ============ PUZZLE 3 : MEMORY SEQUENCE ============
          when S_P3_SHOW =>
            if tick_fast = '1' then
              if led_on = '1' then
                led_on <= '0';
              elsif step = 3 then
                step  <= 0;
                state <= S_P3_IN;
              else
                step   <= step + 1;
                led_on <= '1';
              end if;
            end if;

          when S_P3_IN =>
            if btn_enter = '1' then
              if sw = seq_led(seq, step) then
                if step = 3 then
                  state <= S_WIN;
                else
                  step <= step + 1;
                end if;
              else
                step   <= 0;
                led_on <= '1';
                fail(S_P3_SHOW);              
              end if;
            elsif btn_hint = '1' then
              if hints > 0 then
                hints  <= hints - 1;
                penalty;
                step   <= 0;
                led_on <= '1';
                state  <= S_P3_SHOW;          
              else
                go_msg(CH_H, CH_DASH, '1', S_P3_IN);
              end if;
            end if;

          when S_MSG =>
            if tick_fast = '1' then
              if msg_cnt = 0 then
                state <= ret_state;
              else
                msg_cnt <= msg_cnt - 1;
              end if;
            end if;

          when S_WIN | S_LOSE =>
            null;
        end case;

        if tick_1hz = '1' and playing = '1' then
          if t_tens = 0 and t_ones = 0 then
            state <= S_LOSE;
          elsif t_ones = 0 then
            t_ones <= to_unsigned(9, 4);
            t_tens <= t_tens - 1;
          else
            t_ones <= t_ones - 1;
          end if;
        end if;
      end if;
    end if;
  end process;

  outputs : process(state, btn_view, playing, t_tens, t_ones, idx, sw, target,
                    step, led_on, seq, msg1, msg0, msg_err, tries, blink)
  begin
    char1 <= CH_BLANK;
    char0 <= CH_BLANK;
    if btn_view = '1' and playing = '1' then
      char1 <= hex_ch(t_tens);
      char0 <= hex_ch(t_ones);
    else
      case state is
        when S_IDLE    => char1 <= hex_ch(5);     char0 <= CH_T;      
        when S_P1      => char1 <= hex_ch(idx+1); char0 <= hex_ch(sw); 
        when S_P2      =>
          if target >= 10 then
            char1 <= hex_ch(1);
            char0 <= hex_ch(to_integer(target) - 10);
          else
            char1 <= CH_BLANK;
            char0 <= hex_ch(target);
          end if;
        when S_P3_SHOW => char1 <= CH_DASH;       char0 <= CH_DASH;
        when S_P3_IN   => char1 <= hex_ch(step+1); char0 <= CH_DASH;
        when S_MSG     => char1 <= msg1;          char0 <= msg0;
        when S_WIN     => char1 <= hex_ch(0);     char0 <= CH_P;     
        when S_LOSE    => char1 <= CH_L;          char0 <= CH_O;     
      end case;
    end if;

    case state is
      when S_IDLE | S_LOSE => led <= "0000";
      when S_P3_SHOW =>
        if led_on = '1' then
          led <= seq_led(seq, step);
        else
          led <= "0000";
        end if;
      when S_WIN  => led <= (others => blink);
      when others => led <= lives_bar(tries);   
    end case;

    case state is
      when S_IDLE => rgb <= "000";
      when S_WIN  => rgb <= "010";                 
      when S_LOSE => rgb <= blink & "00";           
      when S_MSG  =>
        if msg_err = '1' then
          rgb <= "100";                             
        else
          rgb <= "001";
        end if;
      when others => rgb <= "001";                 
    end case;
  end process;

  stage <= stage_r;
  win   <= '1' when state = S_WIN  else '0';
  lose  <= '1' when state = S_LOSE else '0';
  rem_tens <= t_tens;
  rem_ones <= t_ones;
  active    <= playing;
end architecture;
