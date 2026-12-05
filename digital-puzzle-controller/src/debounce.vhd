library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic (
    CLK_HZ : natural := 125_000_000;
    MS     : natural := 10            
  );
  port (
    clk   : in  std_logic;
    din   : in  std_logic;
    level : out std_logic;
    rise  : out std_logic
  );
end entity;

architecture rtl of debounce is
  constant LIMIT : natural := (CLK_HZ / 1000) * MS;
  signal s0, s1           : std_logic := '0';
  signal stable, stable_d : std_logic := '0';
  signal cnt              : natural range 0 to LIMIT := 0;
begin
  process(clk)
  begin
    if rising_edge(clk) then
      s0 <= din;
      s1 <= s0;
      if s1 /= stable then
        if cnt = LIMIT then
          stable <= s1;
          cnt    <= 0;
        else
          cnt <= cnt + 1;
        end if;
      else
        cnt <= 0;
      end if;
      stable_d <= stable;
    end if;
  end process;

  level <= stable;
  rise  <= stable and not stable_d;
end architecture;
