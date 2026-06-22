library ieee;
use ieee.std_logic_1164.all;
entity SR_Fila_K3_A0_2 is
    generic (
        Kernel : integer := 3; -- Fijado en 3 para el bloque verde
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
architecture rtl of SR_Fila_K3_A0_2 is
    -- Cadena de señales (shift_chain(3) es la entrada, 2 a 0 son los registros)
    type chain_t is array (0 to Kernel) of std_logic_vector(Bits-1 downto 0);
    signal shift_chain : chain_t;
begin
    shift_chain(Kernel) <= inA;
    --------------------------------------------------------------------
    -- Generación de los Registros (Misma lógica que el K5)
    --------------------------------------------------------------------
    GEN_FILA: for i in Kernel-1 downto 0 generate
        -- i=2 (nuevo) -> pos=0 (bits 15:0)   -> A2
        -- i=1         -> pos=1 (bits 31:16)  -> A1
        -- i=0 (viejo) -> pos=2 (bits 47:32)  -> A0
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
        -- Mapeo invertido: Bit 0 es el más reciente
        outA((pos+1)*Bits - 1 downto pos*Bits) <= shift_chain(i);
    end generate;
end architecture;