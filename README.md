# Ticket Controller (VHDL)

A ticket vending machine controller written in VHDL as a finite state machine, together with a testbench that drives it through a set of transactions. The controller takes a ticket selection, accepts coins, compares the amount inserted with the ticket price, then dispenses the ticket and any change, or refunds the money if the transaction is cancelled. The logic sits in one clocked process, and the testbench instantiates the design, generates a clock and applies stimulus so the outputs can be watched in a waveform.

## How it works

The design declares eight states:

`IDLE`, `TICKET_SELECTION`, `PAYMENT`, `CHECK_PAYMENT`, `DISPENSE`, `RETURN_CHANGE`, `REFUND`, `COMPLETE`

The process runs on every rising edge of `clk`. Each clock it first sets the default outputs (`ticket_disp`, `change_out` and `buzzer` low, `status_led` = `001`), then checks `reset`, then checks `cancel`, and then runs the case statement for the current state.

| State | What it does |
| --- | --- |
| `IDLE` | Sets `status_led` to `000` and waits for `start`. If a valid coin arrives before start, `status_led` is set to `100` (error). |
| `TICKET_SELECTION` | Reads `sel`: 0, 1 or 2 load `price_disp` with 5, 10 or 25 and move to `PAYMENT`. Any other value sets `status_led` to `100` (error) and the state does not change. |
| `PAYMENT` | On `coin_valid`, a coin of 1, 5 or 10 is added to `amount_disp` and the state moves to `CHECK_PAYMENT`. Any other coin value sets `status_led` to `100` (error). |
| `CHECK_PAYMENT` | Compares the two: if `amount_disp` is greater than or equal to `price_disp` it moves to `DISPENSE`, otherwise it goes back to `PAYMENT` for another coin. |
| `DISPENSE` | Sets `ticket_disp` and `status_led` = `010` for one clock. If more money was inserted than the price it moves to `RETURN_CHANGE`, otherwise straight to `COMPLETE`. |
| `RETURN_CHANGE` | Sets `change_out` and `status_led` = `010`, puts `amount_disp - price_disp` on `change_disp`, and moves to `COMPLETE`. |
| `REFUND` | Sets `status_led` = `010`. If any money was inserted it sets `change_out` and returns the whole inserted amount on `change_disp`. Then it moves to `COMPLETE`. |
| `COMPLETE` | Pulses `buzzer`, sets `status_led` to `000`, clears `price_disp`, `amount_disp` and `change_disp`, and returns to `IDLE`. |

## Ticket prices

| `sel` | Ticket | `price_disp` |
| --- | --- | --- |
| 0 | Single | 5 |
| 1 | Day | 10 |
| 2 | Weekly | 25 |

Any other `sel` value is flagged as an error (`status_led` = `100`).

## Coins

Coin values 1, 5 and 10 are accepted and added to `amount_disp`. Any other value presented while `coin_valid` is high is flagged as an error (`status_led` = `100`).

## Outputs

| Signal | Type | Meaning |
| --- | --- | --- |
| `ticket_disp` | `std_logic` | High for one clock in `DISPENSE` |
| `change_out` | `std_logic` | High for one clock in `RETURN_CHANGE` or `REFUND` |
| `buzzer` | `std_logic` | High for one clock in `COMPLETE` |
| `status_led` | `std_logic_vector(2 downto 0)` | `000` Idle, `001` Pay, `010` Dispense, `100` Error |
| `price_disp` | integer, 0 to 63 | Price of the selected ticket |
| `amount_disp` | integer, 0 to 63 | Money inserted so far |
| `change_disp` | integer, 0 to 63 | Change or refund amount |

## Cancel

`cancel` is checked before the state case and only acts in `TICKET_SELECTION`, `PAYMENT` and `CHECK_PAYMENT`. From any of those three states it moves to `REFUND`, which returns everything inserted so far and gives no ticket. In every other state `cancel` has no effect.

## Files

- `src/ticket_controller.vhd` — the design: entity `ticket_controller` with its ports, and architecture `behavior` holding the state machine.
- `src/ticket_controller_tb.vhd` — the testbench: entity `ticket_controller_tb` with no ports, and architecture `sim` that instantiates the design as `dut`, generates a 10 ns clock, and runs eight transactions: a single ticket paid with one coin, a day pass paid with two coins, a weekly pass paid with three coins, a single ticket paid with a 10 (change due), a weekly pass cancelled after one coin, a cancel with no money inserted, a coin inserted before start (error), and a reset in the middle of a transaction. The stimulus process ends with `wait;`, so the simulation keeps running until you stop it.

## How to run the simulation

These steps work in any VHDL simulator; Questa and ModelSim follow the same flow.

1. Create a new project in the simulator.
2. Add both files to the project: `src/ticket_controller.vhd` and `src/ticket_controller_tb.vhd`.
3. Compile both files, design first. The testbench references the design entity, so the design has to be compiled into the library before it.
4. Start the simulation with `ticket_controller_tb` as the top-level entity. It has no ports, which is what a simulator expects from a top level.
5. Add the signals you want to watch to the wave window: `clk`, `reset`, `start`, `cancel`, `coin_valid`, `sel`, `coin_val`, `ticket_disp`, `change_out`, `buzzer`, `status_led`, `price_disp`, `amount_disp`, `change_disp`. Adding `state` inside the design instance (`dut`) shows the state transitions.
6. Run the simulation and look at the waveforms for each transaction.
