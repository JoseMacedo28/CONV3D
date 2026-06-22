library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Bus_Mux_Registered_TB is
end Bus_Mux_Registered_TB;

architecture sim of Bus_Mux_Registered_TB is

    -- Constantes de tiempo
    constant CLK_PERIOD : time := 20 ns; -- 100 MHz

    -- Señales de la interfaz
    signal clk         : std_logic := '0';
    signal rst         : std_logic := '0';
    -- Inicialización con los nuevos patrones solicitados
    signal input_121   : std_logic_vector(1935 downto 0) := (others => '1'); -- "FFFF...F"
    signal input_125   : std_logic_vector(1999 downto 0) := (others => '1'); -- Se asignará "AAAA" en el process
    signal input_126   : std_logic_vector(2015 downto 0) := (others => '1'); -- Se asignará "8888" en el process
    signal sel         : std_logic_vector(1 downto 0)    := "00";
    signal output_data : std_logic_vector(2015 downto 0);

begin

    -- Instancia de la Unidad Bajo Prueba (UUT)
    uut: entity work.Bus_Mux_Registered
        port map (
            clk         => clk,
            rst         => rst,
            input_121   => input_121,
            input_125   => input_125,
            input_126   => input_126,
            sel         => sel,
            output_data => output_data
        );

    -- Generador de Reloj (100 MHz)
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD/2;
        clk <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- Proceso de Estímulos
    stim_proc: process
    begin
        -- 1. Asignación de patrones específicos
        -- input_121 ya es FFFF... por la inicialización (others => '1')
        
        -- input_125 con "AAAA...A" (1010...)
        for i in 0 to (input_125'length/4)-1 loop
            input_125(i*4+3 downto i*4) <= "1010";
        end loop;

        -- input_126 con "8888...8" (1000...)
        for i in 0 to (input_126'length/4)-1 loop
            input_126(i*4+3 downto i*4) <= "1000";
        end loop;

        -- 2. Reset inicial de 2 ciclos de reloj
        rst <= '1';
        wait for CLK_PERIOD * 2;
        
        wait until rising_edge(clk);
        rst <= '0';

        -- 3. sel = 00 -> Deberías ver "FFFF...F" seguido de 80 ceros (padding)
        sel <= "00";
        wait for CLK_PERIOD * 3;

        -- 4. sel = 01 -> Deberías ver "AAAA...A" seguido de 16 ceros (padding)
        wait until rising_edge(clk);
        sel <= "01";
        wait for CLK_PERIOD * 3;

        -- 5. sel = 10 -> Deberías ver "8888...8" (bus completo)
        wait until rising_edge(clk);
        sel <= "10";
        wait for CLK_PERIOD * 3;

        -- 6. sel = 11 -> Salida en cero
        wait until rising_edge(clk);
        sel <= "11";
        wait for CLK_PERIOD * 2;

        -- Fin de la simulación
        assert false report "Simulación con patrones F, A y 8 completada" severity note;
        wait;
    end process;

end sim;