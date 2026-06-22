library ieee;
use ieee.std_logic_1164.all;
entity SR_Fila_K3 is
    generic (
        Kernel : integer := 3; -- Número de registros en la fila
        Bits   : integer := 16  -- Tamaño de cada registro
    );
    port (
        clk    : in  std_logic;
        reset  : in  std_logic;
        en     : in  std_logic;
        inA    : in  std_logic_vector(Bits-1 downto 0);
        -- Salida concatenada (Q_2 & Q_1 & Q_0)
        outA   : out std_logic_vector((Kernel*Bits)-1 downto 0)
    );
end entity;
architecture rtl of SR_Fila_K3 is
    -- Arreglo de señales para conectar los SR entre sí
    type chain_t is array (0 to Kernel) of std_logic_vector(Bits-1 downto 0);
    signal shift_chain : chain_t;
begin
    -- El primer eslabón de la cadena es la entrada externa
    shift_chain(Kernel) <= inA;
    GEN_FILA: for i in Kernel-1 downto 0 generate
        inst_sr: entity work.SR
            generic map (
                N => Bits
            )
            port map (
                clk   => clk,
                reset => reset,
                en    => en,
                D     => shift_chain(i+1), -- Toma el dato del SR anterior (o la entrada)
                Q     => shift_chain(i)    -- Entrega el dato al siguiente y a la salida
            );
        -- Mapeo a la salida outA en el orden solicitado (Q_2, Q_1, Q_0)
        outA((i+1)*Bits - 1 downto i*Bits) <= shift_chain(i);
    end generate;
end architecture;