library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_Matriz_Reconfigurable is
end entity;

architecture bhv of tb_Matriz_Reconfigurable is
    constant BITS    : integer := 16;
    constant PERIOD  : time    := 10 ns; -- 100 MHz

    signal clk          : std_logic := '0';
    signal reset        : std_logic := '0';
    signal ce           : std_logic := '1';
    signal modo_5x5     : std_logic := '1';
    
    signal canal_5x5    : std_logic_vector(BITS-1 downto 0) := (others => '0');
    signal canal_1_3x3  : std_logic_vector(BITS-1 downto 0) := (others => '0');
    signal canal_2_3x3  : std_logic_vector(BITS-1 downto 0) := (others => '0');
    
    signal AK5out       : std_logic_vector((25*BITS)-1 downto 0);
    signal AK3C1out     : std_logic_vector((9*BITS)-1 downto 0);
    signal AK3C2out     : std_logic_vector((9*BITS)-1 downto 0);

begin

    uut: entity work.Matriz_Reconfigurable_K5_K3
        generic map ( BITS => BITS )
        port map (
            clk => clk, reset => reset, ce => ce,
            modo_5x5 => modo_5x5,
            canal_5x5 => canal_5x5,
            canal_1_3x3 => canal_1_3x3,
            canal_2_3x3 => canal_2_3x3,
            AK5out => AK5out,
            AK3C1out => AK3C1out,
            AK3C2out => AK3C2out
        );

    clk_process: process
    begin
        clk <= '0'; wait for PERIOD/2;
        clk <= '1'; wait for PERIOD/2;
    end process;

    stim_proc: process
        variable v_5x5 : integer := 0;
        variable v_c1  : integer := 0;
        variable v_c2  : integer := 1;
    begin
        -----------------------------------------------------------
        -- FASE 1: RESET LARGO INICIAL (Limpieza de tubería)
        -----------------------------------------------------------
        modo_5x5 <= '1';
        reset    <= '1';
        -- Esperamos 60 ciclos para que el '0' llene los Line Buffers
        wait for 1300 ns; 
        
        wait until rising_edge(clk);
        reset    <= '0'; 

        -- FASE 1.1: MODO 5x5 (140 ciclos)
        for i in 1 to 140 loop
            canal_5x5   <= std_logic_vector(to_unsigned(v_5x5, BITS));
            canal_1_3x3 <= std_logic_vector(to_unsigned(v_c1, BITS));
            canal_2_3x3 <= std_logic_vector(to_unsigned(v_c2, BITS));
            
            v_5x5 := v_5x5 + 1;
            v_c1  := v_c1 + 2;
            v_c2  := v_c2 + 2;
            wait until rising_edge(clk);
        end loop;

        -----------------------------------------------------------
        -- FASE 2: RESET DE 2 CICLOS Y CAMBIO DE MODO
        -----------------------------------------------------------
        reset <= '1';
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        
        v_5x5 := 0; v_c1 := 0; v_c2 := 1;
        modo_5x5 <= '0'; -- Cambio a modo 3x3
        reset <= '0';

        -----------------------------------------------------------
        -- FASE 3: MODO 3x3 (50 ciclos)
        -----------------------------------------------------------
        for i in 1 to 50 loop
            canal_5x5   <= std_logic_vector(to_unsigned(v_5x5, BITS));
            canal_1_3x3 <= std_logic_vector(to_unsigned(v_c1, BITS));
            canal_2_3x3 <= std_logic_vector(to_unsigned(v_c2, BITS));
            
            v_5x5 := v_5x5 + 1;
            v_c1  := v_c1 + 2;
            v_c2  := v_c2 + 2;
            wait until rising_edge(clk);
        end loop;

        report "Simulación terminada con éxito y tubería limpia";
        wait;
    end process;

end architecture;