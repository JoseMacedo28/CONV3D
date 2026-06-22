library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity line_buffer_srl_54 is
    generic (
        PIXEL_WIDTH : integer := 16;
        LINE_LENGTH : integer := 54
    );
    port (
        clk  : in  std_logic;
        ce   : in  std_logic;
        din  : in  std_logic_vector(PIXEL_WIDTH-1 downto 0);
        dout : out std_logic_vector(PIXEL_WIDTH-1 downto 0)
    );
end entity;
architecture rtl of line_buffer_srl_54 is
    -- Un arreglo de registros de desplazamiento de 54 bits
    type sh_array_t is array (0 to PIXEL_WIDTH-1) of std_logic_vector(LINE_LENGTH-1 downto 0);
    signal sh : sh_array_t := (others => (others => '0'));
    -- Atributos para que Vivado use los SRL32/SRL16 de las LUTs
    attribute shreg_extract : string;
    attribute shreg_extract of sh : signal is "yes";
    attribute srl_style : string;
    attribute srl_style of sh : signal is "srl";
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if ce = '1' then
                for b in 0 to PIXEL_WIDTH-1 loop
                    -- Desplazamiento: el bit entra por la derecha y sale por la izquierda
                    sh(b) <= sh(b)(LINE_LENGTH-2 downto 0) & din(b);
                end loop;
            end if;
        end if;
    end process;
    -- Salida del último bit de la cadena
    gen_out: for b in 0 to PIXEL_WIDTH-1 generate
        dout(b) <= sh(b)(LINE_LENGTH-1);
    end generate;
end architecture;