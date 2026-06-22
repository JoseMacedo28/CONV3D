library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Bus_Mux_Registered is
    Port (
        clk         : in  STD_LOGIC;
        rst         : in  STD_LOGIC;
        -- Entradas de datos
        input_121   : in  STD_LOGIC_VECTOR(1935 downto 0); 
        input_125   : in  STD_LOGIC_VECTOR(1999 downto 0); 
        input_126   : in  STD_LOGIC_VECTOR(2015 downto 0); 
        sel         : in  STD_LOGIC_VECTOR(1 downto 0);
        -- Salida registrada
        output_data : out STD_LOGIC_VECTOR(2015 downto 0)
    );
end Bus_Mux_Registered;

architecture Behavioral of Bus_Mux_Registered is
    -- Señal interna para la lógica combinacional del multiplexor
    signal mux_result : STD_LOGIC_VECTOR(2015 downto 0);
begin

    -- LÓGICA COMBINACIONAL (Multiplexor + Padding)
    process(sel, input_121, input_125, input_126)
    begin
        case sel is
            when "00" =>
                -- Relleno de 80 ceros (5 palabras de 16 bits)
                mux_result <= input_121 & (79 downto 0 => '0');
                
            when "01" =>
                -- Relleno de 16 ceros (1 palabra de 16 bits)
                mux_result <= input_125 & (15 downto 0 => '0');
                
            when "10" =>
                -- Sin relleno
                mux_result <= input_126;
                
            when others =>
                -- Salida en cero para selección inválida (11)
                mux_result <= (others => '0');
        end case;
    end process;

    -- LÓGICA SECUENCIAL (Registro de Salida)
    process(clk, rst)
    begin
        if rst = '1' then
            -- Reset asíncrono
            output_data <= (others => '0');
        elsif rising_edge(clk) then
            -- Captura el resultado del mux en el flanco de subida
            output_data <= mux_result;
        end if;
    end process;

end Behavioral;