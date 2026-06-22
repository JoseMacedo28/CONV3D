library ieee;
use ieee.std_logic_1164.all;

entity Matriz_Reconfigurable_K5_K3 is
    generic (
        BITS : integer := 16
    );
    port (
        clk          : in  std_logic;
        reset        : in  std_logic;
        ce           : in  std_logic;
        modo_5x5     : in  std_logic; -- '1' para 5x5, '0' para 3x3 (Dual Channel)
        
        -- Entradas independientes
        canal_5x5    : in  std_logic_vector(BITS-1 downto 0);
        canal_1_3x3  : in  std_logic_vector(BITS-1 downto 0);
        canal_2_3x3  : in  std_logic_vector(BITS-1 downto 0);
        
        -- Salidas solicitadas
        AK5out       : out std_logic_vector((25*BITS)-1 downto 0);
        AK3C1out     : out std_logic_vector((9*BITS)-1 downto 0);
        AK3C2out     : out std_logic_vector((9*BITS)-1 downto 0)
    );
end entity;

architecture rtl of Matriz_Reconfigurable_K5_K3 is
    -- Arreglos para manejar los 5 bloques de K5 y sus Line Buffers
    type k5_array_t is array (0 to 4) of std_logic_vector((5*BITS)-1 downto 0);
    signal A0_4 : k5_array_t;
    
    type bus_16_t is array (0 to 4) of std_logic_vector(BITS-1 downto 0);
    signal mux_in_k5, lb10_out, lb16_out : bus_16_t;
    
    -- Señales para el bloque final K3
    signal A0_2_0 : std_logic_vector((3*BITS)-1 downto 0);

begin

--------------------------------------------------------------------
    -- BLOQUES 0 a 4 (Corregidos sin procesos circulares)
    --------------------------------------------------------------------
    GEN_RECONFIG: for i in 0 to 4 generate
    begin
        
        -- Muxes de entrada usando asignación condicional (fuera de proceso)
        -- Esto es mucho más seguro para el simulador
        mux_in_k5(i) <= canal_5x5    when (modo_5x5 = '1' and i = 0) else
                        canal_1_3x3  when (modo_5x5 = '0' and i = 0) else
                        lb16_out(i-1) when (modo_5x5 = '1' and (i=1 or i=2 or i=4)) else
                        lb10_out(i-1) when (modo_5x5 = '0' and (i=1 or i=2 or i=4)) else
                        lb16_out(2)   when (modo_5x5 = '1' and i = 3) else
                        canal_2_3x3  when (modo_5x5 = '0' and i = 3) else
                        (others => '0');

        -- Instancia del Registro K5
        inst_k5: entity work.SR_Fila_K5
            generic map ( Kernel => 5, Bits => BITS )
            port map (
                clk => clk, reset => reset, en => ce,
                inA => mux_in_k5(i), outA => A0_4(i)
            );

        -- Instancia LB 10
        inst_lb10: entity work.line_buffer_srl_54
            generic map ( PIXEL_WIDTH => BITS, LINE_LENGTH => 10 )
            port map (
                clk => clk, ce => ce, 
                din => A0_4(i)((5*BITS)-1 downto (4*BITS)), 
                dout => lb10_out(i)
            );

        -- Instancia LB 16
        inst_lb16: entity work.line_buffer_srl_54
            generic map ( PIXEL_WIDTH => BITS, LINE_LENGTH => 16 )
            port map (
                clk => clk, ce => ce, 
                din => lb10_out(i), 
                dout => lb16_out(i)
            );
    end generate;

    --------------------------------------------------------------------
    -- BLOQUE FINAL K3 (Verde)
    --------------------------------------------------------------------
    -- Recibe de LB10_4 (la última salida del arreglo)
    inst_k3: entity work.SR_Fila_K3_A0_2
        generic map ( Kernel => 3, Bits => BITS )
        port map (
            clk => clk, reset => reset, en => ce,
            inA => lb10_out(4), 
            outA => A0_2_0
        );

    --------------------------------------------------------------------
    -- RECONSTRUCCIÓN DE SALIDAS (Mapeo de Vectores)
    --------------------------------------------------------------------
    
    -- AK5out: A0...A24 (Concatenación de A0_4_4 a A0_4_0)
    AK5out <= A0_4(4) & A0_4(3) & A0_4(2) & A0_4(1) & A0_4(0);

    -- AK3C1out: (B0 B1 B2) & (A2 A3 A4 de A0_4_4) & (A7 A8 A9 de A0_4_3)
    -- Recordar: A2,A3,A4 son los bits [47:0] de A0_4(4)
    -- Recordar: A7,A8,A9 son los bits [47:0] de A0_4(3)
    AK3C1out <= A0_2_0 & A0_4(4)(47 downto 0) & A0_4(3)(47 downto 0);

    -- AK3C2out: (A12 A13 A14 de A0_4_2) & (A17 A18 A19 de A0_4_1) & (A22 A23 A24 de A0_4_0)
    -- Bits [47:0] de cada bloque K5 correspondiente
    AK3C2out <= A0_4(2)(47 downto 0) & A0_4(1)(47 downto 0) & A0_4(0)(47 downto 0);

end architecture;