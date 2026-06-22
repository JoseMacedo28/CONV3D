library ieee;
use ieee.std_logic_1164.all;

entity Top_Memoria_Reconfigurable is
    generic (
        BITS          : integer := 16;
        NUM_MATRICES  : integer := 5;
        K5_SIZE       : integer := 25; -- Elementos en 5x5
        K3_SIZE       : integer := 9   -- Elementos en 3x3
    );
    port (
        clk               : in  std_logic;
        reset             : in  std_logic;
        ce                : in  std_logic;
        modo_5x5          : in  std_logic;
        Canal_5x5_in      : in  std_logic_vector((NUM_MATRICES * BITS) - 1 downto 0);
        Canal_3x3_1_10_in : in  std_logic_vector((2 * NUM_MATRICES * BITS) - 1 downto 0);
        AK5x5out          : out std_logic_vector((NUM_MATRICES * K5_SIZE * BITS) - 1 downto 0);
        AK3x10out         : out std_logic_vector((2 * NUM_MATRICES * K3_SIZE * BITS) - 1 downto 0)
    );
end entity;
architecture rtl of Top_Memoria_Reconfigurable is
    -- Constantes de cálculo para facilitar la lectura del código
    constant BITS_K5_SISTEMA : integer := K5_SIZE * BITS; -- 400 bits
    constant BITS_K3_SISTEMA : integer := K3_SIZE * BITS; -- 144 bits
    type ak3_temp_t is array (0 to NUM_MATRICES-1) of std_logic_vector(BITS_K3_SISTEMA-1 downto 0);
    signal c1_temp, c2_temp : ak3_temp_t;
begin
    --------------------------------------------------------------------
    -- REPLICACIÓN DINÁMICA DE MATRICES
    --------------------------------------------------------------------
    GEN_SISTEMAS: for i in 0 to NUM_MATRICES-1 generate
    begin
        inst_matriz: entity work.Matriz_Reconfigurable_K5_K3
            generic map ( BITS => BITS )
            port map (
                clk         => clk,
                reset       => reset,
                ce          => ce,
                modo_5x5    => modo_5x5,
                -- Segmentación de entradas
                canal_5x5   => Canal_5x5_in((i+1)*BITS-1 downto i*BITS),
                canal_1_3x3 => Canal_3x3_1_10_in((i*2+1)*BITS-1 downto (i*2)*BITS),
                canal_2_3x3 => Canal_3x3_1_10_in((i*2+2)*BITS-1 downto (i*2+1)*BITS),
                -- Mapeo de salidas a buses intermedios/finales
                AK5out      => AK5x5out((i+1)*BITS_K5_SISTEMA-1 downto i*BITS_K5_SISTEMA),
                AK3C1out    => c1_temp(i),
                AK3C2out    => c2_temp(i)
            );
    end generate;
    --------------------------------------------------------------------
    -- ENSAMBLE DEL VECTOR 3x3 (Intercalado C1 y C2)
    --------------------------------------------------------------------
    GEN_OUT_3X3: for i in 0 to NUM_MATRICES-1 generate
    begin
        -- Canal Impar (C1_i)
        AK3x10out((i*2+1)*BITS_K3_SISTEMA-1 downto (i*2)*BITS_K3_SISTEMA)   <= c1_temp(i);
        -- Canal Par (C2_i)
        AK3x10out((i*2+2)*BITS_K3_SISTEMA-1 downto (i*2+1)*BITS_K3_SISTEMA) <= c2_temp(i);
    end generate;
end architecture;