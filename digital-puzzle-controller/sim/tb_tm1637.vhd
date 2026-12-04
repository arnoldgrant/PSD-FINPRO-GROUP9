library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_tm1637 is
end entity;

architecture sim of tb_tm1637 is
  constant T : time := 10 ns;                 
  signal clk  : std_logic := '0';
  signal rst  : std_logic := '1';
  signal scl, sda : std_logic;
  signal dio  : std_logic;                    
  signal ack_drive : std_logic := 'Z';
  signal done : boolean := false;

  constant D0 : std_logic_vector(7 downto 0) := x"73";  
  constant D1 : std_logic_vector(7 downto 0) := x"86";  
  constant D2 : std_logic_vector(7 downto 0) := x"6F";  
  constant D3 : std_logic_vector(7 downto 0) := x"6F";  

  type byte_arr is array (0 to 6) of std_logic_vector(7 downto 0);
  constant EXPECT : byte_arr := (x"40", x"C0", D0, D1, D2, D3, x"8B");
begin
  clk <= not clk after T / 2 when not done;

  dut : entity work.tm1637_driver
    generic map (CLK_HZ => 100_000_000, TICK_HZ => 10_000_000, BRIGHT => 3)
    port map (clk => clk, rst => rst, d0 => D0, d1 => D1, d2 => D2, d3 => D3,
              scl => scl, sda => sda);

  dio <= '0' when sda = '0' else 'H';
  dio <= ack_drive;

  chip : process
    variable b       : std_logic_vector(7 downto 0);
    variable n_bytes : natural := 0;
    variable n_start : natural := 0;
    variable n_stop  : natural := 0;
  begin
    rst <= '1';
    wait for 5 * T;
    rst <= '0';

    while n_bytes < 14 loop
      wait until falling_edge(dio) or dio'event;
      if to_x01(dio) = '0' and scl = '1' then
        n_start := n_start + 1;
        loop
          for i in 0 to 7 loop
            wait until rising_edge(scl);
            b(i) := to_x01(dio);
          end loop;
          wait until falling_edge(scl);
          ack_drive <= '0';
          wait until rising_edge(scl);
          wait until falling_edge(scl);
          ack_drive <= 'Z';
          assert b = EXPECT(n_bytes mod 7)
            report "Byte " & integer'image(n_bytes) & " salah" severity failure;
          n_bytes := n_bytes + 1;
          exit when (n_bytes - 1) mod 7 = 0 or (n_bytes - 1) mod 7 = 5
                 or (n_bytes - 1) mod 7 = 6;
        end loop;
        wait until rising_edge(scl);
        wait until to_x01(dio) = '1';
        assert scl = '1' report "STOP tidak valid" severity failure;
        n_stop := n_stop + 1;
      end if;
    end loop;

    assert n_start = 6 and n_stop = 6
      report "Jumlah START/STOP salah" severity failure;
    report "TM1637 OK: 2 frame (14 byte, 6 transaksi) terkirim benar";
    done <= true;
    wait;
  end process;
end architecture;
