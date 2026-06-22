library ieee;
use ieee.std_logic_1164.all;

entity SR_Parallel_Serial_Stride is
    generic (
        BITS        : integer := 16;
        NUM_SR      : integer := 228;
        STRIDE_K11  : integer := 4;
        LIM_K3      : integer := 209;
        -- Nuevas constantes solicitadas para diseño flexible
        CANALK5     : integer := 5;
        CANALK3     : integer := 14;
        OFFSET_K5   : integer := 31; -- Salto de píxeles entre canales K5
        OFFSET_K3   : integer := 15  -- Salto de píxeles entre canales K3
    );
    port (
        clk         : in  std_logic;
        reset       : in  std_logic;
        ce          : in  std_logic;
        inst        : in  std_logic_vector(1 downto 0); -- "11" Load, "00" K11, "01/10" Stride 1
        buffer_in   : in  std_logic_vector((NUM_SR * BITS) - 1 downto 0);
        -- Salidas acopladas
        outAK11     : out std_logic_vector((4 * BITS) - 1 downto 0);
        outAK5      : out std_logic_vector((CANALK5 * BITS) - 1 downto 0);
        outAK3      : out std_logic_vector((CANALK3 * BITS) - 1 downto 0)
    );
end entity;

architecture rtl of SR_Parallel_Serial_Stride is
    type sr_array_t is array (0 to NUM_SR-1) of std_logic_vector(BITS-1 downto 0);
    signal sr_outputs : sr_array_t;
    signal sr_inputs  : sr_array_t;
begin

    --------------------------------------------------------------------
    -- 1. ESTRUCTURA DE REGISTROS Y LÓGICA DE CORRIMIENTO
    --------------------------------------------------------------------
    GEN_STRIDE_REGS: for i in 0 to NUM_SR-1 generate
    begin
        process(inst, buffer_in, sr_outputs)
            constant bit_low  : integer := (NUM_SR - 1 - i) * BITS;
            constant bit_high : integer := bit_low + BITS - 1;
        begin
            case inst is
                when "11" => -- CAPTURA PARALELA
                    sr_inputs(i) <= buffer_in(bit_high downto bit_low);
                
                when "00" => -- K11: Stride 4 (Salto de 4 en toda la cadena)
                    if i <= (NUM_SR - 1 - STRIDE_K11) then
                        sr_inputs(i) <= sr_outputs(i + STRIDE_K11);
                    else
                        sr_inputs(i) <= (others => '0');
                    end if;
                
                when "01" | "10" => -- K3/K5: Stride 1 hasta LIM_K3, luego Stride 4
                    if i <= LIM_K3 and i < (NUM_SR - 1) then
                        sr_inputs(i) <= sr_outputs(i + 1);
                    elsif i > LIM_K3 and i <= (NUM_SR - 1 - STRIDE_K11) then
                        sr_inputs(i) <= sr_outputs(i + STRIDE_K11);
                    else
                        sr_inputs(i) <= (others => '0');
                    end if;
                    
                when others =>
                    sr_inputs(i) <= (others => '0');
            end case;
        end process;

        inst_sr: entity work.SR
            generic map ( N => BITS )
            port map (
                clk => clk, reset => reset, en => ce,
                D => sr_inputs(i), Q => sr_outputs(i)
            );
    end generate;

    --------------------------------------------------------------------
    -- 2. GENERATE DE SALIDAS (PARAMETRIZADO)
    --------------------------------------------------------------------
    
    -- K11: (SR3 SR2 SR1 SR0)
    outAK11 <= sr_outputs(3) & sr_outputs(2) & sr_outputs(1) & sr_outputs(0);

    -- K5: Basado en la constante CANALK5 (SR0, SR31, SR62...)
    GEN_K5_OUT: for j in 0 to CANALK5-1 generate
    begin
        outAK5((CANALK5-j)*BITS-1 downto (CANALK5-1-j)*BITS) <= sr_outputs(j * OFFSET_K5);
    end generate;

    -- K3: Basado en la constante CANALK3 (SR0, SR15, SR30...)
    GEN_K3_OUT: for k in 0 to CANALK3-1 generate
    begin
        outAK3((CANALK3-k)*BITS-1 downto (CANALK3-1-k)*BITS) <= sr_outputs(k * OFFSET_K3);
    end generate;

end architecture;