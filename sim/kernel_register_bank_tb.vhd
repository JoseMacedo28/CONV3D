library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity kernel_register_bank_tb is
end entity;

architecture sim of kernel_register_bank_tb is
    constant DW : integer := 16;
    constant NR : integer := 126;
    signal clk : std_logic := '0';
    signal reset_gen : std_logic := '0';
    signal ce : std_logic := '1';
    signal sel_mask : std_logic_vector(2 downto 0) := "000";
    signal inA : std_logic_vector((NR * DW) - 1 downto 0);
    signal outA : std_logic_vector((NR * DW) - 1 downto 0);

    constant CLK_PERIOD : time := 10 ns; -- 100 MHz
begin
    uut: entity work.kernel_register_bank
        port map (clk => clk, reset_gen => reset_gen, ce => ce, sel_mask => sel_mask, inA => inA, outA => outA);

    -- Generador de reloj
    clk_process: process begin
        clk <= '0'; wait for CLK_PERIOD/2;
        clk <= '1'; wait for CLK_PERIOD/2;
    end process;

    stim_proc: process
        variable val_unsigned : unsigned(DW-1 downto 0);
    begin
        -- 1. Corrección del orden de inA:
        -- Los 16 MSB (i=125) deben ser FFFF, bajando hasta los 16 LSB (i=0)
        for i in 0 to NR-1 loop
            -- Para que el índice i=125 tenga FFFF:
            val_unsigned := x"FFFF" - to_unsigned((NR-1) - i, DW);
            inA((i+1)*DW - 1 downto i*DW) <= std_logic_vector(val_unsigned);
        end loop;

        -- 2. Asegurar cambios en flancos de SUBIDA
        -- Esperamos a que el reloj esté en '1' para cambiar señales
        wait until rising_edge(clk);
        reset_gen <= '1'; 
        wait until rising_edge(clk); -- 2 ciclos de reset
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait until rising_edge(clk);
        reset_gen <= '0'; 

        -- Probar sel_mask 0 a 5 (3 ciclos cada uno)
        for i in 0 to 5 loop
            sel_mask <= std_logic_vector(to_unsigned(i, 3));
            for j in 1 to 1 loop wait until rising_edge(clk); end loop;
        end loop;

        -- Reset general 1 ciclo + cambio instrucción a 0
        reset_gen <= '1'; sel_mask <= "000"; 
        wait until rising_edge(clk);
        reset_gen <= '0'; 
        wait until rising_edge(clk); wait until rising_edge(clk); -- 2 ciclos espera

        -- ce a 0 por 5 ciclos
        ce <= '0';
        wait until rising_edge(clk); wait until rising_edge(clk); 
        sel_mask <= "001"; -- Al 2do ciclo cambia a 1
        wait until rising_edge(clk);
        sel_mask <= "000"; -- Luego a 0
        wait until rising_edge(clk); wait until rising_edge(clk);

        -- ce a 1 por 1 ciclo
        ce <= '1'; wait until rising_edge(clk);

        -- ce a 0 y instrucción 4 por 3 ciclos
        ce <= '0'; sel_mask <= "100"; 
        for j in 1 to 3 loop wait until rising_edge(clk); end loop;

        -- ce a 1 e instrucción 0
        ce <= '1'; sel_mask <= "000";
        
        wait;
    end process;
end architecture;