library ieee;
use ieee.std_logic_1164.all;
entity SR is
    generic (
        N : integer := 16 -- Cantidad de bits parametrizable
    );
    port (
        clk   : in  std_logic;
        reset : in  std_logic;
        en    : in  std_logic;
        D  : in  std_logic_vector(N-1 downto 0);
        Q : out std_logic_vector(N-1 downto 0)
    );
end entity;
architecture rtl of SR is
begin
    GEN_REGISTROS: for i in 0 to N-1 generate
        inst_ffd: entity work.FFD
            port map (
                D     => D(i),
                clk   => clk,
                reset => reset,
                en    => en,
                Q     => Q(i)
            );
    end generate;
end architecture;