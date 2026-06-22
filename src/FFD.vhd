library ieee;
use ieee.std_logic_1164.all;
entity FFD is
    port(
        D     : in  std_logic;
        clk   : in  std_logic;
        reset : in  std_logic;
        en    : in  std_logic; -- 1. Añadimos el puerto de enable
        Q     : out std_logic
    );
end entity;
architecture rtl of FFD is
    -- Nota: En FPGAs modernas, inicializar señales así es válido para el bitstream
    signal Q1: std_logic := '0'; 
begin
   process(clk)
begin
    if rising_edge(clk) then
        if en = '1' then         -- El Enable es la condición maestra 
            if reset = '1' then  -- El Reset sigue siendo síncrono 
                Q1 <= '0';
            else
                Q1 <= D;
            end if;
        end if;                  -- Si en='0', Q1 mantiene su valor anterior
    end if;
end process;
    Q <= Q1;
end architecture;