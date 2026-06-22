library ieee;
use ieee.std_logic_1164.all;

entity SR_Fila_K11 is
    generic (
        STRIDE      : integer := 4;
        TAP_SIZE    : integer := 3;  -- Los 3 registros del SR_Fila_K3
        BITS        : integer := 16;
        LINE_LEN    : integer := 54;
        TOTAL_OUT   : integer := 11  -- Los 11 datos que quieres en A0_10
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        ce       : in  std_logic;
        
        Ain      : in  std_logic_vector((STRIDE*BITS)-1 downto 0);
        A224_227 : out std_logic_vector((STRIDE*BITS)-1 downto 0);
        A0_10    : out std_logic_vector((TOTAL_OUT*BITS)-1 downto 0)
    );
end entity;

architecture rtl of SR_Fila_K11 is
    -- Matriz para capturar las salidas de los 4 bloques SR (4 filas x 3 columnas)
    type matrix_sr_t is array (0 to STRIDE-1, 0 to TAP_SIZE-1) of std_logic_vector(BITS-1 downto 0);
    signal sr_matrix : matrix_sr_t;

    -- Señal para la salida de los Line Buffers
    type lb_array_t is array (0 to STRIDE-1) of std_logic_vector(BITS-1 downto 0);
    signal lb_data : lb_array_t;

begin

    --------------------------------------------------------------------
    -- 1. GENERATE DE REGISTROS (SR_Fila_K3)
    --------------------------------------------------------------------
    GEN_STRIDE_BLOCKS: for i in 0 to STRIDE-1 generate
        signal outA_tmp : std_logic_vector((TAP_SIZE*BITS)-1 downto 0);
    begin
        inst_sr: entity work.SR_Fila_K3
            generic map ( Kernel => TAP_SIZE, Bits => BITS )
            port map (
                clk => clk, reset => reset, en => ce,
                inA => Ain((i+1)*BITS-1 downto i*BITS),
                outA => outA_tmp
            );

        -- Distribuimos la salida outA (48 bits) en nuestra matriz interna
        GEN_MATRIX: for j in 0 to TAP_SIZE-1 generate
            sr_matrix(i, j) <= outA_tmp((j+1)*BITS-1 downto j*BITS);
        end generate;
    end generate;

    --------------------------------------------------------------------
    -- 2. GENERATE DE LINE BUFFERS (A224_227)
    --------------------------------------------------------------------
    GEN_LINE_BUFFERS: for i in 0 to STRIDE-1 generate
        inst_lb: entity work.line_buffer_srl_54
            generic map ( PIXEL_WIDTH => BITS, LINE_LENGTH => LINE_LEN )
            port map (
                clk => clk, ce => ce,
                din => sr_matrix(i, 0), -- Toma el LSB (el más viejo)
                dout => lb_data(i)
            );
        -- Asignación a la salida final A224_227 (A227 A226 A225 A224)
        A224_227((i+1)*BITS-1 downto i*BITS) <= lb_data(i);
    end generate;

--------------------------------------------------------------------
    -- 3. GENERATE DE SALIDA DINÁMICA (Orden: A0 A1 A2 ... A10)
    --------------------------------------------------------------------
    -- Queremos que:
    -- Los bits más significativos del vector sean A0
    -- Los bits menos significativos del vector sean A10
    --------------------------------------------------------------------
    GEN_A0_10: for k in 0 to TOTAL_OUT-1 generate
        -- Invertimos la posición en el vector de salida:
        -- Cuando k=0 (A0), se guarda en el rango más alto: (175 downto 160)
        -- Cuando k=10 (A10), se guarda en el rango más bajo: (15 downto 0)
        
        constant pos : integer := (TOTAL_OUT - 1 - k);
    begin
        A0_10((pos+1)*BITS-1 downto pos*BITS) <= sr_matrix(k mod STRIDE, k / STRIDE);
    end generate;

end architecture;