library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity conv_126_dsp48e1_pipeline is
  generic (
    data_width : integer := 16;
    data_out   : integer := 39
  );
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    -- Ahora el bus es de 126 * 16 bits
    a   : in  std_logic_vector((126*data_width)-1 downto 0);
    b   : in  std_logic_vector((126*data_width)-1 downto 0);
    y   : out std_logic_vector(data_out-1 downto 0)
  );
end entity;

architecture rtl of conv_126_dsp48e1_pipeline is
  constant N             : integer := 126;              -- Nueva cantidad de entradas
  constant product_width : integer := 2*data_width;      -- 32 bits
  constant sum_width     : integer := product_width + 7; -- 39 bits
  constant result_width  : integer := data_out;          -- 39 bits
  attribute use_dsp        : string;
  attribute keep_hierarchy : string;
  attribute keep_hierarchy of rtl : architecture is "yes";

  -- Productos registrados
  type prod_array_t is array (0 to N-1) of signed(product_width-1 downto 0);
  signal p : prod_array_t;
  attribute use_dsp of p : signal is "yes";

  -- Registro de salida
  signal y_r : signed(result_width-1 downto 0);
  function get_elem(vec : std_logic_vector; idx : integer; w : integer) return signed is
  begin
    return signed(vec((idx+1)*w - 1 downto idx*w));
  end function;

  --------------------------------------------------------------------
  -- CONFIGURACIÓN DEL ÁRBOL (126 -> 63 -> 32 -> 16 -> 8 -> 4 -> 2 -> 1)
  --------------------------------------------------------------------

  constant L0 : integer := 63; -- 126 / 2
  constant L1 : integer := 32; -- 63 / 2 = 31 + 1 (impar)
  constant L2 : integer := 16; -- 32 / 2
  constant L3 : integer := 8;  -- 16 / 2
  constant L4 : integer := 4;  -- 8 / 2
  constant L5 : integer := 2;  -- 4 / 2
  constant L6 : integer := 1;  -- 2 / 2

  type sum0_t is array (0 to L0-1) of signed(sum_width-1 downto 0);
  type sum1_t is array (0 to L1-1) of signed(sum_width-1 downto 0);
  type sum2_t is array (0 to L2-1) of signed(sum_width-1 downto 0);
  type sum3_t is array (0 to L3-1) of signed(sum_width-1 downto 0);
  type sum4_t is array (0 to L4-1) of signed(sum_width-1 downto 0);
  type sum5_t is array (0 to L5-1) of signed(sum_width-1 downto 0);
  type sum6_t is array (0 to L6-1) of signed(sum_width-1 downto 0);

  signal s0 : sum0_t; signal s1 : sum1_t; signal s2 : sum2_t;
  signal s3 : sum3_t; signal s4 : sum4_t; signal s5 : sum5_t;
  signal s6 : sum6_t;

begin

  -- STAGE 1: 126 Multiplicaciones en DSPs
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        p <= (others => (others => '0'));
      else
        for i in 0 to N-1 loop
          p(i) <= resize(get_elem(a, i, data_width) * get_elem(b, i, data_width), product_width);
        end loop;
      end if;
    end if;
  end process;

  -- Nivel 0: 126 -> 63 (Sumas directas, todas pares)
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then s0 <= (others => (others => '0'));
      else
        for i in 0 to L0-1 loop
          s0(i) <= resize(p(2*i), sum_width) + resize(p(2*i + 1), sum_width);
        end loop;
      end if;
    end if;
  end process;

  -- Nivel 1: 63 -> 32 (Aquí 63 es impar, el último elemento de s0 pasa directo)
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then s1 <= (others => (others => '0'));
      else
        for i in 0 to L1-1 loop
          if (2*i + 1) <= (L0-1) then
            s1(i) <= s0(2*i) + s0(2*i + 1);
          else
            s1(i) <= s0(2*i); -- Elemento 63 de s0
          end if;
        end loop;
      end if;
    end if;
  end process;

  -- Niveles 2 al 6: Sumas pares (32 -> 16 -> 8 -> 4 -> 2 -> 1)
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        s2 <= (others => (others => '0')); s3 <= (others => (others => '0'));
        s4 <= (others => (others => '0')); s5 <= (others => (others => '0'));
        s6 <= (others => (others => '0'));
      else
        for i in 0 to L2-1 loop s2(i) <= s1(2*i) + s1(2*i + 1); end loop;
        for i in 0 to L3-1 loop s3(i) <= s2(2*i) + s2(2*i + 1); end loop;
        for i in 0 to L4-1 loop s4(i) <= s3(2*i) + s3(2*i + 1); end loop;
        for i in 0 to L5-1 loop s5(i) <= s4(2*i) + s4(2*i + 1); end loop;
        s6(0) <= s5(0) + s5(1);
      end if;
    end if;
  end process;

  -- Registro final de salida
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then y_r <= (others => '0');
      else y_r <= resize(s6(0), result_width);
      end if;
    end if;
  end process;

  y <= std_logic_vector(y_r);

end architecture;