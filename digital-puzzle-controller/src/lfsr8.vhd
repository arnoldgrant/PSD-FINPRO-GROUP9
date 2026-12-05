library ieee;
use ieee.std_logic_1164.all;

entity lfsr8 is
  port (
    clk : in  std_logic;
    q   : out std_logic_vector(7 downto 0)
  );
end entity;

architecture rtl of lfsr8 is
  signal r : std_logic_vector(7 downto 0) := x"A5";  
begin
  process(clk)
  begin
    if rising_edge(clk) then
      r <= r(6 downto 0) & (r(7) xor r(5) xor r(4) xor r(3));
    end if;
  end process;
  q <= r;
end architecture;
