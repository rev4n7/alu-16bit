# 16-bit Parallel ALU (Verilog)

A 16-bit ALU with seven operations. Unlike a typical ALU, which outputs one result chosen by an opcode, every operation here has its own enable bit and its own output, so several results come out of the same inputs in one step.

![ALU design](images/alu16_design.png)

**Result:** self-checking testbench, 528 tests, 4752 checks, 0 errors. Three bugs injected on purpose, all three caught.

---

## Interface

| Port | Dir | Width | Description |
|---|---|---|---|
| `a` | in | 16 | operand A (two's complement) |
| `b` | in | 16 | operand B (two's complement) |
| `select` | in | 7 | one enable bit per operation (see below) |
| `sum` | out | 16 | `a + b` |
| `diff` | out | 16 | `a - b` |
| `comp` | out | 2 | signed compare code |
| `and_out` | out | 16 | `a & b` |
| `xor_out` | out | 16 | `a ^ b` |
| `shifta` | out | 16 | `a << 1` |
| `shiftb` | out | 16 | `b << 1` |
| `add_ovf` | out | 1 | signed overflow on add |
| `sub_ovf` | out | 1 | signed overflow on subtract |

### Select mapping

| Bit | Operation | Output |
|---|---|---|
| `select[6]` | add | `sum`, `add_ovf` |
| `select[5]` | subtract | `diff`, `sub_ovf` |
| `select[4]` | compare | `comp` |
| `select[3]` | AND | `and_out` |
| `select[2]` | XOR | `xor_out` |
| `select[1]` | shift A left by 1 | `shifta` |
| `select[0]` | shift B left by 1 | `shiftb` |

Any combination of bits can be on at once. An output whose bit is off is 0.

### Compare code

| `comp` | Meaning |
|---|---|
| `00` | compare not enabled |
| `01` | a < b |
| `10` | a > b |
| `11` | a = b |

The comparison is signed.

---

## Design decisions

**16 bits.** Wide enough to be a realistic datapath. The catch: with 2³² input pairs per operation, exhaustive testing isn't practical in simulation, so verification uses corner cases plus random inputs.

**Parallel outputs instead of an opcode and one result.** Several results come out of the same inputs in one step, for example subtract and compare together. A single operation is not faster than in a normal ALU; the gain is getting several results at once. The cost is more output wires and a bigger testbench, since combinations of select bits need checking too.

**Select gates the inputs of the expensive units.** For add and subtract, the inputs are ANDed with a mask made from the enable bit (`{16{select[i]}}`). When a unit is off, its inputs sit at 0 and its carry chain stops switching (operand isolation). The cheap units (AND, XOR, shifts) gate the output instead, because masking their inputs would cost as many gates as the unit itself. The power saving is reasoned, not measured: measuring it needs synthesis and power tools.

**Compare reuses the subtractor.** There is no separate comparator. The subtractor runs when subtract **or** compare is enabled, and `diff` only shows when subtract is enabled. From the raw difference:
- equal: `a - b == 0`
- a < b: `sign(a - b) XOR overflow`. When subtraction overflows, the sign bit of the result is wrong, and XOR with the overflow flips it back.

**Two overflow flags.** Add and subtract can run at the same time, so one shared flag couldn't say which one overflowed.
- Add overflows when `a` and `b` have the **same** sign and the result's sign differs.
- Subtract overflows when `a` and `b` have **different** signs and the result's sign differs from `a`'s.

**Overflow is flagged, not corrected.** The true answer doesn't fit in the signed 16-bit range, so the output is the wrapped value and the flag tells the user not to trust it.

**Shift by a fixed 1, of `a` or `b`.** A fixed shift is just rewiring, with no gates (visible in the schematic). Two enable bits let the user shift either input, or both.

---

## Verification

`tb_alu16.v` is a self-checking testbench. For every test it sets `a`, `b` and `select`, waits, computes the expected value of all 9 outputs, and compares.

The expected values don't reuse the RTL's logic, so a bug in the design is unlikely to be repeated in the check:
- compare uses `$signed(a) < $signed(b)` instead of the sign-XOR-overflow formula
- overflow uses 32-bit integer arithmetic and checks whether the true result fits in -32768..32767, instead of the sign-bit rules
- every expected value follows the enable rule: the operation's result if its bit is on, 0 if it's off

| Test set | Tests | Checks |
|---|---|---|
| Directed: `5 + 3`, `30000 + 30000` (add overflow), `30000 - (-30000)` (subtract overflow) | 3 | 27 |
| Corner pairs: every pair of `0000`, `0001`, `7FFF`, `8000`, `FFFF` | 25 | 225 |
| Random `a`, `b` and `select` | 500 | 4500 |
| **Total** | **528** | **4752, 0 errors** |

Random `select` values cover partial combinations, such as compare on with subtract off. The 500 random tests hit 124 of the 128 possible select patterns.

### Testing the testbench

To make sure the testbench can actually catch bugs, I injected three into the ALU, one at a time:

| Injected bug | How it showed up | Errors |
|---|---|---|
| Swapped compare codes `01` and `10` | `comp` wrong whenever compare is on and a ≠ b | 259 |
| Subtractor masked by `select[5]` only | compare on, subtract off: subtractor sees 0 − 0, `comp` says equal | 114 |
| XNOR replaced by XOR in `add_ovf` | false and missed add overflows | 140 |

All three were caught.

![Waveform](images/waveform.png)

---

## Bugs I hit while building it

- **1-bit wire.** A masked operand was declared as `wire a1;` with no width, so only bit 0 survived.
- **Silent new wire.** I first assigned to `add` instead of the output `sum`. That is legal Verilog: it quietly creates a new 1-bit wire and leaves `sum` undriven. `` `default_nettype none`` turns this into a compile error.
- **Compare read the gated output.** My first version of overflow and less-than used `diff` (the output, 0 when subtract is off) instead of the raw difference, which would have broken compare whenever it ran without subtract.
- **Testbench expected `xxxx`.** Two expected values were declared but never assigned. Using `!==` instead of `!=` caught it; with `!=` the comparison against `x` would have silently passed.
- **Check counter.** The counter was first inside the fail branch and later counted only passes, so "0 errors" didn't prove tests had run. It now counts every check.

**Note:** `sub_ovf` uses an unsized `0` in `? overflow : 0`, so Yosys builds a 32-bit mux (`$40` in the schematic) and only bit 0 reaches `sub_ovf`. Functionally harmless.

---

## Schematic

Generated by Yosys from `alu16.v`, at RTL level (before mapping to gates). The square cells are the operators the RTL describes (`$add`, `$sub`, `$and`, `$mux`...); the rounded boxes are bit-slicing, which is only wiring.

![Schematic](images/alu16_schematic.png)

---

## Run it

Requires Icarus Verilog and GTKWave (and Yosys for the schematic).

```bash
iverilog -Wall -o sim alu16.v tb_alu16.v
vvp sim
gtkwave dump.vcd
```

Schematic:

```bash
yosys -p "read_verilog alu16.v; proc; opt; show -format svg -prefix alu16_schematic"
```

## Files

| File | Contents |
|---|---|
| `alu16.v` | the ALU |
| `tb_alu16.v` | self-checking testbench |
| `images/` | design page, schematic, waveform |

## Tools

Verilog · Icarus Verilog · GTKWave · Yosys
