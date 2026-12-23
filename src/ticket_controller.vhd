library ieee;
use ieee.std_logic_1164.all;

entity ticket_controller is
    port (
        clk, reset, start, cancel, coin_valid : in std_logic;
        sel      : in integer range 0 to 3;    -- 0 = Single, 1 = Day, 2 = Weekly
        coin_val : in integer range 0 to 15;   -- coin value: 1, 5 or 10

        ticket_disp, change_out, buzzer : out std_logic;
        status_led : out std_logic_vector(2 downto 0);  -- 000 Idle, 001 Pay, 010 Dispense, 100 Error
        price_disp, amount_disp, change_disp : buffer integer range 0 to 63
    );
end ticket_controller;

architecture behavior of ticket_controller is
    -- the 8 states of the diagram (S0 .. S7)
    type state_type is (IDLE, TICKET_SELECTION, PAYMENT, CHECK_PAYMENT,
                        DISPENSE, RETURN_CHANGE, REFUND, COMPLETE);
    signal state : state_type := IDLE;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            -- default values
            ticket_disp <= '0';  change_out <= '0';  buzzer <= '0';
            status_led  <= "001";

            if reset = '1' then
                state <= IDLE;
                price_disp <= 0;  amount_disp <= 0;  change_disp <= 0;
                status_led <= "000";

            -- cancel works from S1, S2 and S3 (before the ticket is dispensed)
            elsif cancel = '1' and (state = TICKET_SELECTION or
                                    state = PAYMENT or state = CHECK_PAYMENT) then
                state <= REFUND;

            else
                case state is

                    when IDLE =>                                  -- S0: wait for start
                        status_led <= "000";
                        if start = '1' then
                            state <= TICKET_SELECTION;
                        elsif coin_valid = '1' then
                            status_led <= "100";                  -- coin before start = error
                        end if;

                    when TICKET_SELECTION =>                      -- S1: choose ticket type
                        if    sel = 0 then price_disp <= 5;  state <= PAYMENT;
                        elsif sel = 1 then price_disp <= 10; state <= PAYMENT;
                        elsif sel = 2 then price_disp <= 25; state <= PAYMENT;
                        else  status_led <= "100";                -- invalid selection
                        end if;

                    when PAYMENT =>                               -- S2: insert money
                        if coin_valid = '1' then
                            if coin_val = 1 or coin_val = 5 or coin_val = 10 then
                                amount_disp <= amount_disp + coin_val;
                                state <= CHECK_PAYMENT;
                            else
                                status_led <= "100";              -- invalid coin
                            end if;
                        end if;

                    when CHECK_PAYMENT =>                         -- S3: compare amount with price
                        if amount_disp >= price_disp then
                            state <= DISPENSE;
                        else
                            state <= PAYMENT;
                        end if;

                    when DISPENSE =>                              -- S4: give the ticket
                        ticket_disp <= '1';  status_led <= "010";
                        if amount_disp > price_disp then
                            state <= RETURN_CHANGE;
                        else
                            state <= COMPLETE;
                        end if;

                    when RETURN_CHANGE =>                         -- S5: give the extra money back
                        change_out  <= '1';  status_led <= "010";
                        change_disp <= amount_disp - price_disp;
                        state <= COMPLETE;

                    when REFUND =>                                -- S6: give all money back
                        status_led <= "010";
                        if amount_disp > 0 then
                            change_out  <= '1';
                            change_disp <= amount_disp;
                        end if;
                        state <= COMPLETE;

                    when COMPLETE =>                              -- S7: finish and clear
                        buzzer <= '1';  status_led <= "000";
                        price_disp <= 0;  amount_disp <= 0;  change_disp <= 0;
                        state <= IDLE;

                end case;
            end if;
        end if;
    end process;
end behavior;
