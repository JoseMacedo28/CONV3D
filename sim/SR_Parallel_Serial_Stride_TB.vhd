library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SR_Parallel_Serial_Stride_TB is
end entity;

architecture sim of SR_Parallel_Serial_Stride_TB is

    -- Parámetros del sistema
    constant BITS       : integer := 16;
    constant NUM_SR     : integer := 228;
    constant CLK_PERIOD : time    := 10 ns; -- 100 MHz

    -- Señales de conexión
    signal clk          : std_logic := '0';
    signal reset        : std_logic := '0';
    signal ce           : std_logic := '1';
    signal inst         : std_logic_vector(1 downto 0) := "00";
    signal buffer_in    : std_logic_vector((NUM_SR * BITS) - 1 downto 0);
    
    -- Salidas
    signal outAK11      : std_logic_vector((4 * BITS) - 1 downto 0);
    signal outAK5       : std_logic_vector((5 * BITS) - 1 downto 0);
    signal outAK3       : std_logic_vector((14 * BITS) - 1 downto 0);

begin

    -- Instancia de la Unidad Bajo Prueba (UUT)
    uut: entity work.SR_Parallel_Serial_Stride
        generic map (
            BITS    => BITS,
            NUM_SR  => NUM_SR
        )
        port map (
            clk          => clk,
            reset        => reset,
            ce           => ce,
            inst         => inst,
            buffer_in    => buffer_in,
            outAK11      => outAK11,
            outAK5       => outAK5,
            outAK3       => outAK3
        );

    -- Generador de Reloj (100 MHz)
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD/2;
        clk <= '1';
        wait for CLK_PERIOD/2;
    end process;

    -- Llenado del buffer con secuencia incremental: 0x0001, 0x0002... 0x00E4
    -- Se asigna de forma que SR_0 reciba 0x0001 (MSB del bus)
    generate_buffer: process
    begin
        for i in 0 to NUM_SR-1 loop
            -- i=0 (SR0) -> 1, i=227 (SR227) -> 228 (0x00E4)
            buffer_in((NUM_SR-i)*BITS-1 downto (NUM_SR-1-i)*BITS) <= 
                std_logic_vector(to_unsigned(i + 1, BITS));
        end loop;
        wait;
    end process;

    -- Proceso de Estímulos
    stim_proc: process
    begin
        -- 1. Reset inicial: 2 ciclos de reloj
        reset <= '1';
        wait for CLK_PERIOD * 2;
        
        wait until rising_edge(clk);
        reset <= '0';

        -- 2. Modo LOAD (inst = 11): Captura paralela de 0x0001 a 0x00E4
        inst <= "11";
        wait for CLK_PERIOD;

        -- 3. Modo K11 (inst = 00): Stride 4 por 10 ciclos
        -- Deberías ver en outAK11 cómo entran los datos saltando de 4 en 4
        wait until rising_edge(clk);
        inst <= "00";
        wait for CLK_PERIOD * 10;

        -- 4. Recarga (inst = 11) por 1 ciclo
        wait until rising_edge(clk);
        inst <= "11";
        wait for CLK_PERIOD;

        -- 5. Modo Stride 1 (inst = 01) por 10 ciclos
        -- Movimiento normal de registro de corrimiento
        wait until rising_edge(clk);
        inst <= "01";
        wait for CLK_PERIOD * 10;

        -- 6. Recarga (inst = 11) por 1 ciclo
        wait until rising_edge(clk);
        inst <= "11";
        wait for CLK_PERIOD;

        -- 7. Modo Stride 1 alternativo (inst = 10) por 10 ciclos
        wait until rising_edge(clk);
        inst <= "10";
        wait for CLK_PERIOD * 10;

        -- Fin de la simulación
        assert false report "Simulación terminada. Verifica los saltos en el visor de ondas." severity note;
        wait;
    end process;

end architecture;