library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.puzzle_pkg.all;

entity tb_puzzle_fsm is
end entity;

architecture sim of tb_puzzle_fsm is
  constant T : time := 10 ns;
  signal clk       : std_logic := '0';
  signal rst       : std_logic := '1';
  signal tick_1hz  : std_logic := '0';
  signal tick_fast : std_logic := '0';
  signal sw        : std_logic_vector(3 downto 0) := "0000";
  signal btn_enter, btn_hint, btn_start, btn_view : std_logic := '0';
  signal rnd       : unsigned(7 downto 0) := x"5A";
  signal char1, char0 : char_t;
  signal led       : std_logic_vector(3 downto 0);
  signal rgb       : std_logic_vector(2 downto 0);
  signal stage     : unsigned(1 downto 0);
  signal win, lose : std_logic;
  signal done      : boolean := false;

  constant MSG_TICKS : positive := 2;
begin
  clk <= not clk after T / 2 when not done;

  process(clk)
  begin
    if rising_edge(clk) then
      rnd <= rnd + 37;
    end if;
  end process;

  dut : entity work.puzzle_fsm
    generic map (MSG_TICKS => MSG_TICKS)
    port map (
      clk => clk, rst => rst, tick_1hz => tick_1hz, tick_fast => tick_fast,
      sw => sw, btn_enter => btn_enter, btn_hint => btn_hint,
      btn_start => btn_start, btn_view => btn_view,
      rnd => std_logic_vector(rnd),
      char1 => char1, char0 => char0, led => led, rgb => rgb,
      stage => stage, win => win, lose => lose
    );

  stim : process
    variable rec : nibble_array(0 to 3);
    variable tgt : natural;

    procedure pulse(signal s : out std_logic) is
    begin
      wait until falling_edge(clk);
      s <= '1';
      wait until falling_edge(clk);
      s <= '0';
    end procedure;

    procedure skip_msg is
    begin
      for i in 1 to MSG_TICKS loop
        pulse(tick_fast);
      end loop;
    end procedure;

    procedure enter_digit(v : std_logic_vector(3 downto 0)) is
    begin
      sw <= v;
      pulse(btn_enter);
    end procedure;
  begin
    wait for 5 * T;
    rst <= '0';
    wait for 2 * T;

    pulse(btn_start);
    assert char1 = CH_P and char0 = hex_ch(1) report "T1: pesan P1 tidak muncul" severity failure;
    skip_msg;
    assert stage = "01" report "T1: stage bukan 1" severity failure;
    report "T1 OK: game dimulai";

    enter_digit(x"1"); enter_digit(x"2"); enter_digit(x"3"); enter_digit(x"4");
    assert char1 = hex_ch(14) and char0 = CH_R report "T2: 'Er' tidak muncul" severity failure;
    assert led = "0011" report "T2: nyawa tidak berkurang" severity failure;
    assert rgb = "100" report "T2: RGB bukan merah" severity failure;
    skip_msg;
    report "T2 OK: password salah terdeteksi, nyawa = 2";

    pulse(btn_hint);
    assert char1 = CH_H and char0 = hex_ch(2) report "T3: hint salah" severity failure;
    skip_msg;
    btn_view <= '1';
    wait until falling_edge(clk);
    assert char1 = hex_ch(8) and char0 = hex_ch(9) report "T3: penalti waktu salah" severity failure;
    btn_view <= '0';
    report "T3 OK: hint + penalti 10 detik";

    enter_digit(x"2"); enter_digit(x"0"); enter_digit(x"2"); enter_digit(x"6");
    assert char1 = CH_P and char0 = hex_ch(2) report "T4: pesan P2 tidak muncul" severity failure;
    skip_msg;
    assert stage = "10" report "T4: stage bukan 2" severity failure;
    report "T4 OK: password benar";

    if char1 = hex_ch(1) then tgt := 10 + to_integer(char0); else tgt := to_integer(char0); end if;
    enter_digit(std_logic_vector(to_unsigned(tgt, 4) xor "1111"));   -- sengaja salah
    assert led = "0001" report "T5: nyawa tidak jadi 1" severity failure;
    skip_msg;
    for r in 1 to 3 loop
      if char1 = hex_ch(1) then tgt := 10 + to_integer(char0); else tgt := to_integer(char0); end if;
      report "T5: soal ronde " & integer'image(r) & " = " & integer'image(tgt);
      enter_digit(std_logic_vector(to_unsigned(tgt, 4)));
    end loop;
    assert char1 = CH_P and char0 = hex_ch(3) report "T5: pesan P3 tidak muncul" severity failure;
    skip_msg;
    report "T5 OK: puzzle biner selesai";

    for i in 0 to 3 loop
      rec(i) := led;
      assert led = "0001" or led = "0010" or led = "0100" or led = "1000"
        report "T6: LED bukan one-hot" severity failure;
      pulse(tick_fast);
      assert led = "0000" report "T6: LED tidak mati saat jeda" severity failure;
      pulse(tick_fast);
    end loop;
    assert char1 = hex_ch(1) and char0 = CH_DASH report "T6: belum masuk mode input" severity failure;
    for i in 0 to 3 loop
      enter_digit(rec(i));
    end loop;
    assert win = '1' report "T6: tidak menang" severity failure;
    assert char1 = hex_ch(0) and char0 = CH_P report "T6: 'OP' tidak tampil" severity failure;
    report "T6 OK: urutan memory benar -> PINTU TERBUKA";

    pulse(btn_start);
    skip_msg;
    for i in 1 to 100 loop
      pulse(tick_1hz);
    end loop;
    assert lose = '1' report "T7: tidak kalah saat waktu habis" severity failure;
    assert char1 = CH_L and char0 = CH_O report "T7: 'Lo' tidak tampil" severity failure;
    report "T7 OK: timeout -> terkunci";

    pulse(btn_start);
    skip_msg;
    for k in 1 to 3 loop
      enter_digit(x"F"); enter_digit(x"F"); enter_digit(x"F"); enter_digit(x"F");
      if k < 3 then skip_msg; end if;
    end loop;
    assert lose = '1' report "T8: tidak kalah setelah 3x salah" severity failure;
    report "T8 OK: batas percobaan -> terkunci";

    report "===== SEMUA TEST LULUS =====";
    done <= true;
    wait;
  end process;
end architecture;
