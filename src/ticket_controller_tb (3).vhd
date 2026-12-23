library ieee;
use ieee.std_logic_1164.all;

entity ticket_controller_tb is
end ticket_controller_tb;

architecture sim of ticket_controller_tb is
    signal clk, reset, start, cancel, coin_valid : std_logic := '0';
    signal sel      : integer range 0 to 3  := 0;
    signal coin_val : integer range 0 to 15 := 0;
    signal ticket_disp, change_out, buzzer : std_logic;
    signal status_led : std_logic_vector(2 downto 0);
    signal price_disp, amount_disp, change_disp : integer range 0 to 63;
begin
    dut : entity work.ticket_controller
        port map (clk => clk, reset => reset, start => start, cancel => cancel,
                  coin_valid => coin_valid, sel => sel, coin_val => coin_val,
                  ticket_disp => ticket_disp, change_out => change_out,
                  buzzer => buzzer, status_led => status_led,
                  price_disp => price_disp, amount_disp => amount_disp,
                  change_disp => change_disp);

    clk <= not clk after 5 ns;   -- clock period = 10 ns

    process
    begin
        reset <= '1'; wait for 20 ns; reset <= '0'; wait for 20 ns;

        -- Test 1: Single Ride (5), insert 5  -> ticket, no change
        sel <= 0; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        coin_val <= 5; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 100 ns;

        -- Test 2: Day Pass (10), insert 5 + 5  -> ticket
        sel <= 1; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        coin_val <= 5; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 30 ns;
        coin_val <= 5; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 100 ns;

        -- Test 3: Weekly Pass (25), insert 10 + 10 + 5  -> ticket
        sel <= 2; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        coin_val <= 10; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 30 ns;
        coin_val <= 10; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 30 ns;
        coin_val <= 5;  coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 100 ns;

        -- Test 4: Single Ride (5), insert 10  -> ticket + change 5
        sel <= 0; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        coin_val <= 10; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 100 ns;

        -- Test 5: Weekly Pass (25), insert 10, cancel  -> refund 10, no ticket
        sel <= 2; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        coin_val <= 10; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 30 ns;
        cancel <= '1'; wait for 10 ns; cancel <= '0'; wait for 100 ns;

        -- Test 6: select a ticket, cancel without money  -> no refund, no ticket
        sel <= 1; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        cancel <= '1'; wait for 10 ns; cancel <= '0'; wait for 100 ns;

        -- Test 7: insert a coin before start  -> error (status_led = 100)
        coin_val <= 5; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 50 ns;

        -- Test 8: reset in the middle of a transaction
        sel <= 2; start <= '1'; wait for 10 ns; start <= '0'; wait for 20 ns;
        coin_val <= 10; coin_valid <= '1'; wait for 10 ns; coin_valid <= '0'; wait for 30 ns;
        reset <= '1'; wait for 20 ns; reset <= '0'; wait for 50 ns;

        wait;
    end process;
end sim;
