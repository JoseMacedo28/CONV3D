library ieee;
use ieee.std_logic_1164.all;

entity SR_MATRIZ_K3 is
    generic (
        BITS        : integer := 16;
        KERNEL_SIZE : integer := 3;  -- Filas de la matriz (3 para 3x3)
        LB_LEN      : integer := 12  -- Longitud del Line Buffer
    );
    port (
        clk    : in  std_logic;
        reset  : in  std_logic;
        ce     : in  std_logic;
        inA    : in  std_logic_vector(BITS-1 downto 0);
        -- Salida final: (A0 A1 A2 A3 A4 A5 A6 A7 A8)
        outA   : out std_logic_vector((KERNEL_SIZE * KERNEL_SIZE * BITS)-1 downto 0)
    );
end entity;

architecture rtl of SR_MATRIZ_K3 is
    -- Definimos el ancho de cada fila (ej. 3 registros * 16 bits = 48 bits)
    constant ROW_WIDTH : integer := KERNEL_SIZE * BITS;

    -- Arreglo para conectar los Line Buffers entre filas
    type lb_connect_t is array (0 to KERNEL_SIZE) of std_logic_vector(BITS-1 downto 0);
    signal lb_signals : lb_connect_t;

    -- Arreglo para capturar las salidas de cada fila SR
    type rows_out_t is array (0 to KERNEL_SIZE-1) of std_logic_vector(ROW_WIDTH-1 downto 0);
    signal rows : rows_out_t;

begin

    -- La entrada del sistema alimenta la primera señal de la cadena
    lb_signals(0) <= inA;

    --------------------------------------------------------------------
    -- GENERACIÓN DINÁMICA DE LA ESTRUCTURA (SR + LB)
    --------------------------------------------------------------------
    GEN_MATRIZ: for i in 0 to KERNEL_SIZE-1 generate
    begin

        -- Instancia de la Fila de Registros (SR_Fila_K3_A0_2)
        inst_sr: entity work.SR_Fila_K3_A0_2
            generic map ( 
                Kernel => KERNEL_SIZE, 
                Bits   => BITS 
            )
            port map (
                clk   => clk,
                reset => reset,
                en    => ce,
                inA   => lb_signals(i),
                outA  => rows(i) -- Entrega (A6-A8), (A3-A5) o (A0-A2) según el índice
            );
        -- Lógica para los Line Buffers (Excepto en la última fila)
        GEN_LB: if i < KERNEL_SIZE-1 generate
            inst_lb: entity work.line_buffer_srl_54
                generic map ( 
                    PIXEL_WIDTH => BITS, 
                    LINE_LENGTH => LB_LEN 
                )
                port map (
                    clk  => clk,
                    ce   => ce,
                    -- Los 16 bits más significativos (el dato más viejo de la fila)
                    din  => rows(i)(ROW_WIDTH-1 downto ROW_WIDTH-BITS),
                    dout => lb_signals(i+1)
                );
        end generate;
        -- i=0 -> rows(0) son A6, A7, A8 (Van al final del vector)
        -- i=2 -> rows(2) son A0, A1, A2 (Van al inicio del vector)
        outA((KERNEL_SIZE-i)*ROW_WIDTH-1 downto (KERNEL_SIZE-1-i)*ROW_WIDTH) <= rows(i);

    end generate;

end architecture;