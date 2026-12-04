library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package puzzle_pkg is
  subtype char_t is unsigned(4 downto 0);
  constant CH_DASH  : char_t := to_unsigned(16, 5);  
  constant CH_BLANK : char_t := to_unsigned(17, 5); 
  constant CH_P     : char_t := to_unsigned(18, 5);  
  constant CH_L     : char_t := to_unsigned(19, 5);  
  constant CH_R     : char_t := to_unsigned(20, 5);  
  constant CH_H     : char_t := to_unsigned(21, 5);  
  constant CH_O     : char_t := to_unsigned(22, 5);  
  constant CH_T     : char_t := to_unsigned(23, 5);  

  subtype nibble_t is std_logic_vector(3 downto 0);
  type nibble_array is array (natural range <>) of nibble_t;

  function hex_ch(n : std_logic_vector(3 downto 0)) return char_t;
  function hex_ch(n : unsigned(3 downto 0)) return char_t;
  function hex_ch(n : natural) return char_t;
end package;

package body puzzle_pkg is
  function hex_ch(n : std_logic_vector(3 downto 0)) return char_t is
  begin
    return resize(unsigned(n), 5);
  end function;

  function hex_ch(n : unsigned(3 downto 0)) return char_t is
  begin
    return resize(n, 5);
  end function;

  function hex_ch(n : natural) return char_t is
  begin
    return to_unsigned(n mod 16, 5);
  end function;
end package body;
