library ieee;
use ieee.std_logic_1164.all;

entity SR_Fila_K5 is
    generic (
        Kernel : integer := 5; -- Configurable para 5 (azul) o 3 (verde)
        Bits   : integer := 16 
    );
    port (
        clk    : in  std_logic;
        reset  : in  std_logic;
        en     : in  std_logic;
        inA    : in  std_logic_vector(Bits-1 downto 0);
        outA   : out std_logic_vector((Kernel*Bits)-1 downto 0)
    );
end entity;
architecture rtl of SR_Fila_K5 is
    -- Cadena de señales para los registros (shift_chain(5) es la entrada)
    type chain_t is array (0 to Kernel) of std_logic_vector(Bits-1 downto 0);
    signal shift_chain : chain_t;
begin
    shift_chain(Kernel) <= inA;
    --------------------------------------------------------------------
    -- Generación de los Registros de Silicio (SR)
    --------------------------------------------------------------------
    GEN_FILA: for i in Kernel-1 downto 0 generate
        -- Constante local para invertir el orden en el vector de salida
        -- i=4 (nuevo) -> pos=0 (bits 15:0)
        -- i=0 (viejo) -> pos=4 (bits 79:64)
        constant pos : integer := (Kernel - 1 - i);
    begin
        inst_sr: entity work.SR
            generic map ( N => Bits )
            port map (
                clk   => clk,
                reset => reset,
                en    => en,
                D     => shift_chain(i+1),
                Q     => shift_chain(i)
            );
        outA((pos+1)*Bits - 1 downto pos*Bits) <= shift_chain(i);
    end generate;
end architecture;