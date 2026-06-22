library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_SR_MATRIZ_K11 is
-- Los TB no llevan puertos
end entity;

architecture bhv of tb_SR_MATRIZ_K11 is
    -- Parámetros (Asegúrate que coincidan con tu SR_MATRIZ_K11)
    constant STRIDE   : integer := 4;
    constant BITS     : integer := 16;
    constant K_SIZE   : integer := 11;
    constant PERIOD   : time    := 10 ns; -- 100 MHz

    -- Señales para conectar a la UUT
    signal clk   : std_logic := '0';
    signal reset : std_logic := '0';
    signal ce    : std_logic := '1';
    signal Ain   : std_logic_vector((STRIDE*BITS)-1 downto 0) := (others => '0');
    signal Aout  : std_logic_vector((K_SIZE*K_SIZE*BITS)-1 downto 0);

begin

    -- Instancia de tu diseño
    uut: entity work.SR_MATRIZ_K11
        generic map (
            K_SIZE   => K_SIZE,
            STRIDE   => STRIDE,
            BITS     => BITS,
            LINE_LEN => 54 
        )
        port map (
            clk   => clk,
            reset => reset,
            ce    => ce,
            Ain   => Ain,
            Aout  => Aout
        );

    -- Generador de Reloj
    clk_process: process
    begin
        clk <= '0'; wait for PERIOD/2;
        clk <= '1'; wait for PERIOD/2;
    end process;

    -- Generador de Estímulos
    stim_proc: process
        variable v_count : integer := 0;
    begin
        -- Reset inicial (2 ciclos)
        reset <= '1';
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        
        -- Quitamos reset en flanco de subida
        reset <= '0';
        
        -- Enviamos 2400 muestras de 4 en 4
        for i in 0 to 2399 loop
            -- Ain = (A3 A2 A1 A0)
            Ain(15 downto 0)  <= std_logic_vector(to_unsigned(v_count, 16));
            Ain(31 downto 16) <= std_logic_vector(to_unsigned(v_count + 1, 16));
            Ain(47 downto 32) <= std_logic_vector(to_unsigned(v_count + 2, 16));
            Ain(63 downto 48) <= std_logic_vector(to_unsigned(v_count + 3, 16));
            
            v_count := v_count + 4;
            wait until rising_edge(clk);
        end loop;

        -- Fin de prueba
        report "Simulación terminada correctamente";
        wait;
    end process;

end architecture;