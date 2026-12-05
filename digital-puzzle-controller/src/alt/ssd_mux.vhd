library ieee;
use ieee.std_logic_1164.all;
use work.puzzle_pkg.all;

entity ssd_mux is
  generic (
    CLK_HZ     : natural := 125_000_000;
    REFRESH_HZ : natural := 1000;
    ACTIVE_LOW : boolean := false     
  );
  port (
    clk : in  std_logic;
    ch1 : in  char_t;                
    ch0 : in  char_t;                 
    seg : out std_logic_vector(6 downto 0);
    sel : out std_logic               
  );
end entity;

architecture rtl of ssd_mux is
  constant DIV : natural := CLK_HZ / (2 * REFRESH_HZ);
  signal cnt   : natural range 0 to DIV - 1 := 0;
  signal digit : std_logic := '0';
  signal cur   : char_t;
  signal seg_i : std_logic_vector(6 downto 0);
begin
  process(clk)
  begin
    if rising_edge(clk) then
      if cnt = DIV - 1 then
        cnt   <= 0;
        digit <= not digit;
      else
        cnt <= cnt + 1;
      end if;
      if ACTIVE_LOW then
        seg <= not seg_i;
      else
        seg <= seg_i;
      end if;
      sel <= digit;
    end if;
  end process;

  cur <= ch1 when digit = '1' else ch0;

  u_dec : entity work.seg7_decoder port map (ch => cur, seg => seg_i);
end architecture;
