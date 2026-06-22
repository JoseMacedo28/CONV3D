library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity conv_126_dsp48e1_pipeline_tb is
end entity;

architecture sim of conv_126_dsp48e1_pipeline_tb is

    constant BITS       : integer := 16;
    constant N          : integer := 126;
    constant CLK_PERIOD : time    := 10 ns;

    signal clk   : std_logic := '0';
    signal rst   : std_logic := '0';
    signal a     : std_logic_vector((N*BITS)-1 downto 0) := (others => '0');
    signal b     : std_logic_vector((N*BITS)-1 downto 0) := (others => '0');
    signal y     : std_logic_vector(38 downto 0);

    -- Función para generar vectores con un mismo valor en todas las posiciones
    function fill_vector(val : integer) return std_logic_vector is
        variable tmp : std_logic_vector((N*BITS)-1 downto 0);
    begin
        for i in 0 to N-1 loop
            tmp((i+1)*BITS-1 downto i*BITS) := std_logic_vector(to_signed(val, BITS));
        end loop;
        return tmp;
    end function;

    -- Reutilizamos la función incremental de antes
    function generate_vector(start_val : integer) return std_logic_vector is
        variable tmp : std_logic_vector((N*BITS)-1 downto 0);
    begin
        for i in 0 to N-1 loop
            tmp((N-i)*BITS-1 downto (N-1-i)*BITS) := std_logic_vector(to_unsigned(start_val + i, BITS));
        end loop;
        return tmp;
    end function;

begin

    uut: entity work.conv_126_dsp48e1_pipeline
        generic map ( data_width => BITS, data_out => 39 )
        port map ( clk => clk, rst => rst, a => a, b => b, y => y );

    clk_process : process
    begin
        clk <= '0'; wait for CLK_PERIOD/2;
        clk <= '1'; wait for CLK_PERIOD/2;
    end process;

    stim_proc: process
    begin
        -- RESET inicial
        rst <= '1';
        wait for CLK_PERIOD * 2;
        wait until rising_edge(clk);
        rst <= '0';

        ----------------------------------------------------------------
        -- ETAPA 1: Ventana deslizante (Ya probada)
        ----------------------------------------------------------------
        a <= (others => '0');
        a((N*BITS)-1 downto (N-1)*BITS) <= std_logic_vector(to_unsigned(1, BITS));
        for j in 1 to 20 loop
            b <= generate_vector(j);
            wait until rising_edge(clk);
        end loop;

        ----------------------------------------------------------------
        -- ETAPA 2: Convolución Completa A = B (Ya probada)
        ----------------------------------------------------------------
        wait until rising_edge(clk);
        a <= generate_vector(1);
        b <= generate_vector(1);
        wait for CLK_PERIOD * 10;

        ----------------------------------------------------------------
        -- ETAPA 3: LÍMITE POSITIVO MÁXIMO
        ----------------------------------------------------------------
        -- Todas las entradas a y b valen 32767
        wait until rising_edge(clk);
        a <= fill_vector(32767);
        b <= fill_vector(32767);
        wait for CLK_PERIOD * 12; -- Esperamos a que el pipeline se llene

        ----------------------------------------------------------------
        -- ETAPA 4: LÍMITE NEGATIVO MÁXIMO (A+ * B-)
        ----------------------------------------------------------------
        -- a = 32767 (Positivo max), b = -32768 (Negativo max)
        -- Resultado esperado: Muy negativo
        wait until rising_edge(clk);
        a <= fill_vector(32767);
        b <= fill_vector(-32768);
        wait for CLK_PERIOD * 12;

        ----------------------------------------------------------------
        -- FIN
        ----------------------------------------------------------------
        wait for CLK_PERIOD * 10;
        assert false report "Simulación Finalizada" severity note;
        wait;
    end process;

end architecture;