library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity kernel_register_bank is
    generic (
        data_width : integer := 8; 
        num_regs   : integer := 126;
        KS1 : integer := 1; KS2 : integer := 4;
        KS3 : integer := 8; KS4 : integer := 10;
        K3  : integer := 3; K5  : integer := 5
    );
    port (
        clk        : in  std_logic;
        reset_gen  : in  std_logic; 
        ce         : in  std_logic; 
        sel_mask   : in  std_logic_vector(2 downto 0); 
        inA        : in  std_logic_vector((num_regs * data_width) - 1 downto 0);
        outA       : out std_logic_vector((num_regs * data_width) - 1 downto 0)
    );
end entity;

architecture structural of kernel_register_bank is
    signal mask_logic          : std_logic_vector(num_regs - 1 downto 0);
    signal internal_resets_reg : std_logic_vector(num_regs - 1 downto 0);
    
    type reg_bus_t is array (0 to num_regs - 1) of std_logic_vector(data_width - 1 downto 0);
    signal d_bus, q_bus : reg_bus_t;

    attribute dont_touch : string; 
    attribute dont_touch of internal_resets_reg : signal is "true";
begin

    -- 1. Generación de la máscara (Combinacional)
    process(sel_mask)
    begin
        mask_logic <= (others => '0');
        case sel_mask is
            when "001" => mask_logic((K5*K5*KS1)-1 downto 0) <= (others => '1');
            when "010" => mask_logic((K3*K3*KS2)-1 downto 0) <= (others => '1');
            when "011" => mask_logic((K3*K3*KS3)-1 downto 0) <= (others => '1');
            when "100" => mask_logic((K3*K3*KS4)-1 downto 0) <= (others => '1');
            when others => mask_logic <= (others => '0');
        end case;
    end process;

    -- 2. Pipeline para la máscara utilizando el componente SR adjunto
    -- Se usa '1' en el enable para que siempre capture la máscara actual
    MASK_PIPELINE : entity work.SR
        generic map ( N => num_regs )
        port map (
            clk   => clk,
            reset => reset_gen,
            en    => '1', 
            D     => mask_logic,
            Q     => internal_resets_reg
        );

    -- 3. Instanciación con Reset Combinado
    GEN_SR_BANK: for i in 0 to num_regs - 1 generate
        signal effective_reset : std_logic;
    begin
        effective_reset <= reset_gen or internal_resets_reg(i);
        d_bus(i) <= inA((i+1)*data_width - 1 downto i*data_width);
        
        SR_inst : entity work.SR
            generic map ( N => data_width )
            port map (
                clk   => clk,
                reset => effective_reset,
                en    => ce,
                D     => d_bus(i),
                Q     => q_bus(i)
            );
            
        outA((i+1)*data_width - 1 downto i*data_width) <= q_bus(i);
    end generate;
end architecture;