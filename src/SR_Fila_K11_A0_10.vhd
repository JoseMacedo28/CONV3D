library ieee;
use ieee.std_logic_1164.all;

entity SR_Fila_K11_A0_10 is
    generic (
        STRIDE      : integer := 4;
        TAP_SIZE    : integer := 3;  -- 3 registros por cada SR_Fila_K3
        BITS        : integer := 16;
        TOTAL_OUT   : integer := 11  -- Los 11 datos finales en A0_10
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        ce       : in  std_logic;
        Ain      : in  std_logic_vector((STRIDE*BITS)-1 downto 0);
        A0_10    : out std_logic_vector((TOTAL_OUT*BITS)-1 downto 0)
    );
end entity;

architecture rtl of SR_Fila_K11_A0_10 is
    -- Matriz interna
    type matrix_sr_t is array (0 to STRIDE-1, 0 to TAP_SIZE-1) of std_logic_vector(BITS-1 downto 0);
    signal sr_matrix : matrix_sr_t;

    -- PROTECCIÓN: Estos atributos solo viven aquí y no afectan a otros archivos
    attribute shreg_extract : string;
    attribute shreg_extract of sr_matrix : signal is "no"; -- Prohíbe convertir a LUT-SRL
    attribute keep : string;
    attribute keep of sr_matrix : signal is "true";       -- Evita que Vivado borre el bit 12
begin
    --------------------------------------------------------------------
    -- 1. INSTANCIACIÓN DE LOS REGISTROS DE CORRIMIENTO (SR_Fila_K3)
    --------------------------------------------------------------------
    GEN_STRIDE_BLOCKS: for i in 0 to STRIDE-1 generate
        signal outA_tmp : std_logic_vector((TAP_SIZE*BITS)-1 downto 0);
    begin
        inst_sr: entity work.SR_Fila_K3
            generic map ( 
                Kernel => TAP_SIZE, 
                Bits   => BITS 
            )
            port map (
                clk   => clk, 
                reset => reset, 
                en    => ce,
                inA   => Ain((i+1)*BITS-1 downto i*BITS), -- Toma A3, A2, A1 o A0
                outA  => outA_tmp
            );

        -- Distribuimos los 48 bits de salida en la matriz (j=0 es el más viejo)
        GEN_MATRIX: for j in 0 to TAP_SIZE-1 generate
            sr_matrix(i, j) <= outA_tmp((j+1)*BITS-1 downto j*BITS);
        end generate;
    end generate;

    --------------------------------------------------------------------
    -- 2. GENERATE DE SALIDA DINÁMICA (Mapeo A0...A10)
    --------------------------------------------------------------------
    -- Mapeo para que el vector final se lea como (A0, A1, A2... A10)
    --------------------------------------------------------------------
    GEN_A0_10: for k in 0 to TOTAL_OUT-1 generate
        -- pos 10 = A0 (MSB del vector de salida)
        -- pos 0  = A10 (LSB del vector de salida)
        constant pos : integer := (TOTAL_OUT - 1 - k);
    begin
        A0_10((pos+1)*BITS-1 downto pos*BITS) <= sr_matrix(k mod STRIDE, k / STRIDE);
    end generate;

end architecture;