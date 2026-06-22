library ieee;
use ieee.std_logic_1164.all;

entity SR_MATRIZ_K3_4 is
    generic (
        BITS        : integer := 16;
        NUM_MAT     : integer := 4;  -- Número de instancias
        KERNEL_SIZE : integer := 3;
        LB_LEN      : integer := 12
    );
    port (
        clk    : in  std_logic;
        reset  : in  std_logic;
        ce     : in  std_logic;
        -- Entradas independientes para cada una de las 4 matrices
        inA_bus : in  std_logic_vector((NUM_MAT * BITS)-1 downto 0);
        -- Salida acoplada: (outA_0 outA_1 outA_2 outA_3)
        outA_total : out std_logic_vector((NUM_MAT * KERNEL_SIZE * KERNEL_SIZE * BITS)-1 downto 0)
    );
end entity;

architecture rtl of SR_MATRIZ_K3_4 is
    -- Constante para el tamaño de salida de una sola matriz 3x3 (9 píxeles * 16 bits = 144 bits)
    constant SINGLE_MAT_OUT : integer := KERNEL_SIZE * KERNEL_SIZE * BITS;

    -- Tipo para manejar las salidas individuales antes de la concatenación final
    type matrix_outs_t is array (0 to NUM_MAT-1) of std_logic_vector(SINGLE_MAT_OUT-1 downto 0);
    signal matrix_outputs : matrix_outs_t;

begin

    --------------------------------------------------------------------
    -- GENERACIÓN DE LAS 4 INSTANCIAS DE SR_MATRIZ_K3
    --------------------------------------------------------------------
    GEN_CUATRO_MATRICES: for i in 0 to NUM_MAT-1 generate
    begin
        inst_matriz_k3: entity work.SR_MATRIZ_K3
            generic map (
                BITS        => BITS,
                KERNEL_SIZE => KERNEL_SIZE,
                LB_LEN      => LB_LEN
            )
            port map (
                clk    => clk,
                reset  => reset,
                ce     => ce,
                -- Se segmenta el bus de entrada (inA_0 es el rango más bajo)
                inA    => inA_bus((i+1)*BITS-1 downto i*BITS),
                -- Se guarda la salida en el arreglo temporal
                outA   => matrix_outputs(i)
            );
        -- Según tu requerimiento: outA_0 va en la parte más significativa
        -- i=0 -> outA_0 -> Posición más alta del vector final
        -- i=3 -> outA_3 -> Posición más baja del vector final
        outA_total((NUM_MAT-i)*SINGLE_MAT_OUT-1 downto (NUM_MAT-1-i)*SINGLE_MAT_OUT) <= matrix_outputs(i);
        
    end generate;

end architecture;