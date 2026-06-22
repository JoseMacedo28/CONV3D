library ieee;
use ieee.std_logic_1164.all;

entity SR_MATRIZ_K11 is
    generic (
        K_SIZE      : integer := 11; -- Tamaño de la ventana (11x11)
        STRIDE      : integer := 4;
        TAP_SIZE    : integer := 3;
        BITS        : integer := 16;
        LINE_LEN    : integer := 54
    );
    port (
        clk    : in  std_logic;
        reset  : in  std_logic;
        ce     : in  std_logic;
        Ain    : in  std_logic_vector((STRIDE*BITS)-1 downto 0);
        Aout   : out std_logic_vector((K_SIZE * K_SIZE * BITS)-1 downto 0)
    );
end entity;

architecture rtl of SR_MATRIZ_K11 is
    -- Definimos un tipo para las conexiones de los Line Buffers
    type chain_lb_t is array (0 to K_SIZE-1) of std_logic_vector((STRIDE*BITS)-1 downto 0);
    signal lb_connect : chain_lb_t;
    -- Tipo para capturar las salidas A0_10 de cada fila (cada una de 176 bits)
    type row_out_t is array (0 to K_SIZE-1) of std_logic_vector((K_SIZE*BITS)-1 downto 0);
    signal rows : row_out_t;
begin
    -- La entrada del sistema alimenta a la primera fila
    lb_connect(0) <= Ain;
    --------------------------------------------------------------------
    -- GENERATE DE FILAS (0 a 10)
    --------------------------------------------------------------------
    GEN_FILAS: for i in 0 to K_SIZE-1 generate
    begin
        -- CASO 1: Filas de la 0 a la 9 (Requieren Line Buffers para la siguiente)
        GEN_NORMAL: if i < K_SIZE-1 generate
            inst_fila_std: entity work.SR_Fila_K11
                generic map (
                    STRIDE    => STRIDE,
                    TAP_SIZE  => TAP_SIZE,
                    BITS      => BITS,
                    LINE_LEN  => LINE_LEN,
                    TOTAL_OUT => K_SIZE
                )
                port map (
                    clk      => clk,
                    reset    => reset,
                    ce       => ce,
                    Ain      => lb_connect(i),
                    A224_227 => lb_connect(i+1), -- Alimenta a la siguiente fila
                    A0_10    => rows(i)          -- Salida de datos para el kernel
                );
        end generate;
        -- CASO 2: La última fila (Fila 10 / K_SIZE-1)
        -- Solo registros, sin Line Buffers (SR_Fila_K11_A0_10)
        GEN_ULTIMA: if i = K_SIZE-1 generate
            inst_fila_last: entity work.SR_Fila_K11_A0_10
                generic map (
                    STRIDE    => STRIDE,
                    TAP_SIZE  => TAP_SIZE,
                    BITS      => BITS,
                    TOTAL_OUT => K_SIZE
                )
                port map (
                    clk    => clk,
                    reset  => reset,
                    ce     => ce,
                    Ain    => lb_connect(i),
                    A0_10  => rows(i) -- Último muestreo del kernel
                );
        end generate;
        -- Concatenación dinámica a la salida Aout
        -- Colocamos la fila i en su posición correspondiente
        -- i=0 (A0_10_0) va en los bits más bajos del vector total
        -- i=10 (A0_10_10) va en los bits más altos
        Aout((i+1)*(K_SIZE*BITS)-1 downto i*(K_SIZE*BITS)) <= rows(i);
    end generate;
end architecture;