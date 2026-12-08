# Proposal: A Proof-Gated Lean → RTL Compiler

#### AI generated

_Draft for discussion with the MeLoDe PI and a formal-methods co-advisor (e.g. Prof. Chakraborty, Prof. Singh or Prof. Gupta, IIT Bombay) · December 2026_

---

## 1. Problem

Digital verification is mostly testbenches: directed tests, constrained-random stimulus and coverage closure. They typically take more effort than the design itself. They sample behaviour rather than cover it, and their reference models are more code that can share the design's mistakes. Formal property verification (SVA + JasperGold/SymbiYosys) is exhaustive, but it runs **after** the design is written, as a separate and optional step. Nothing stops an unverified design from being synthesised.

## 2. Idea

A hardware compiler in which **correctness is a precondition for compilation**:

1. Designs are written in a Lean 4 embedded HDL.
2. Every module carries a **contract** written in an SVA-style property language embedded in Lean, with operators such as `always`, `implies`, `within k cycles` and valid/ready handshake rules. The contract states assumptions on inputs and guarantees on outputs.
3. **The design compiles only if every contract is proven.** A missing proof, a `sorry`, or an unapproved axiom is a build error, just like a type error.
4. Proofs are found by **deterministic decision procedures with no AI in the loop**: `simp`, `omega`, `decide`, `bv_decide` (SAT with checked certificates) and k-induction. Anything automation cannot close is proven by hand and committed next to the design. Builds are reproducible: same input, same proofs, same netlist.
5. Only then is SystemVerilog emitted and synthesised to a netlist with Yosys. A SAT-based equivalence check (`eqy`) confirms the emitted RTL matches the proven Lean model, which closes the extraction gap.
6. The same contracts are also emitted as **SVA assertions** in the output RTL, so downstream simulation and FPV tools check them as well, and the components drop into a conventional SystemVerilog flow.

**Goal:** for every component built this way, **functional testbenches are no longer needed**. The proof is the verification. Proven components accumulate into a **pre-verified digital component library**.

## 3. What exists and what's new

- **Sparkle HDL** (Lean 4, Clash-style) emits SystemVerilog and, for some circuit shapes, proves the IR matches the Lean definition. It has no contract language and no gating.
- **CktFormalizer** has an LLM write Lean HDL and uses Yosys equivalence after extraction. Its proofs come from the LLM, and its build is not gated on properties.
- **Kami (Coq), Lutsig and Vericert** are verified hardware and HLS in other provers. They are research tools that do not emit SVA and are not built as component libraries.
- **Rtl2lean and CircuitProver** go RTL → Lean, the opposite direction, and their theorems are generated from the design itself, which is the self-reference problem described in the discussion notes.

**New in this project:**

1. **Proof as a build gate**, with an axiom audit (`#print axioms`) and a strict mode that bans `native_decide`/`bv_decide` for certification-grade builds.
2. **An SVA-style contract language with Lean semantics**, so properties look familiar to hardware engineers and export as real SVA.
3. **A deterministic proof cascade** in place of an LLM, with a measured automation rate: what fraction of a realistic component library closes with no human proof.
4. **Contract composition**: connecting components with matching handshake contracts yields the end-to-end theorem with little or no new proof.
5. **One spec, many implementations**: ripple-carry, carry-lookahead and Kogge-Stone adders all proven against `BitVec.add`, so designers can swap them for PPA without touching upstream proofs.

## 4. Scope and honest limits

- **What "no testbenches" covers:** functional correctness of contracted components. Timing closure, CDC, power, and integration with unverified IP still need their usual flows. The claim should be stated as exactly that.
- **Where automation runs out:** parametric designs (all depths N), wide multipliers and dividers, and pipeline ↔ ISA refinement. These need human-written proofs, which the build then replays deterministically.
- **PPA:** verified designs may be slower or larger than hand-tuned RTL. Measure it and report it.
- **Trusted base:** the Lean kernel, the emitter (covered by the equivalence check), Yosys/`eqy`, and the contract semantics. A wrong contract gives a correct proof of the wrong thing, so contracts should be anchored to independent specs (`BitVec`, IEEE-754, RISC-V Sail, AMBA) wherever one exists.

## 5. Plan

| Phase | Approx. duration | Work | Output |
|---|---|---|---|
| 0. Ramp-up | 1 month | Lean 4, `bv_decide`, Sparkle internals; read the priority papers from the discussion notes | Decide whether to build on Sparkle (recommended) or a minimal custom HDL |
| 1. Contract language | 2 months | Signals as streams (`Nat → BitVec w`); a SVA fragment with Lean semantics; valid/ready contracts | Contracts that can be stated and proven by hand |
| 2. The gate | 1 month | A Lake build step that fails on unproven contracts, `sorry`, or disallowed axioms; strict mode | Build that refuses unverified hardware |
| 3. Proof cascade | 2 months | A `hw_auto` tactic: simp → omega → `bv_decide` → k-induction, deterministic and logged | Automation-rate numbers |
| 4. Back end | 1–2 months | SV + SVA emission, Yosys netlist, `eqy` equivalence check in the build | Proven Lean → checked netlist on the DE1-SoC |
| 5. Library + evaluation | 2–3 months | Adders, multipliers, FIFO, skid buffer, arbiter, plus components from your own work (LIF neuron, RISC-V ALU and register file); a composed datapath | Paper draft |

**Evaluation:**
- **Mutation study:** inject realistic bugs (off-by-one, width truncation, handshake violation) and compare how often the gate rejects them against a conventional testbench.
- **Automation rate** and **human proof effort** per component.
- **PPA** against hand-written RTL on the same FPGA.
- **Composition:** how much new proof the composed datapath needs.

**Venues:** FMCAD, DAC, ICCAD, DATE; CPP for the library; LATTE workshop for an early version. Post on arXiv first.

## 6. Immediate next steps

1. Prototype the gate on one tiny component: a counter or skid buffer with a hand-written contract, a build that fails when the proof is removed, and Sparkle-emitted SV that passes `eqy`.
2. Use that prototype as the "small result" for the pitch to the MeLoDe PI and a CSE co-advisor.
3. External contacts once the prototype works: Tobias Grosser (`bv_decide`, Lean-MLIR) and Thomas Bourgeat (composable hardware proofs).

## 7. Link to the analog project

This is the digital half of a **verified mixed-signal component library**. The analog half is [[Proposal - Formally Verified Analog Building Blocks in Lean 4]]. Both use the same assume/guarantee contract style, and they meet at data converters, where an ADC's analog error bound becomes the input assumption of the digital block that follows it.
