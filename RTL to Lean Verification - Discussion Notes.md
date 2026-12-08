
### This document is an AI generated compilation of a conversation. 
_Compiled 7 December 2026_

---

## 1. Starting point: Rtl2lean

**Paper:** Lyu et al., _Rtl2lean: Automated RTL-to-Lean Translation with Hierarchical Theorem Generation and Lemma Reuse_ ([arXiv 2607.16855](https://arxiv.org/abs/2607.16855))

**How it works**

- A **deterministic** compiler (PySlang AST → IR → Lean 4) turns SystemVerilog into a Lean model with `State`, `Inputs`, `Outputs` and a single-cycle `step` function.
- It builds a four-layer theorem library:
    1. combinational semantics
    2. sequential blocks
    3. step-level (reset, determinism, FSM transitions)
    4. reachability and invariants
- An LLM proposes intermediate lemmas. Only lemmas accepted by the Lean kernel enter the reusable pool.
- It was evaluated on 6 OpenCores designs, with 403 theorems, all checked.

**Gaps identified**

- **Translator fidelity is assumed, not tested.** There is no co-simulation or equivalence check against the RTL.
- **The theorems are self-referential.** They are generated from the RTL itself, so they describe the design rather than judge it. A buggy design gets correct lemmas about its buggy behaviour.
- **No audit of `sorry` or axioms is described.**
- The 100% proof rate shows that the Lean artifacts check, not that they match the hardware.

---

## 2. Where trust actually lives

The LLM **cannot** produce a false proof that Lean accepts. The kernel rejects anything that isn't a real proof. The only exceptions are `sorry`, extra `axiom`s, and `native_decide`/`bv_decide`, which rely on the `Lean.ofReduceBool` axiom. All of these can be detected with `#print axioms`.

So the real failure modes are:

|Failure mode|What happens|Fix|
|---|---|---|
|**Translator / semantic gap**|Proofs are true of the Lean model but false in silicon. Causes include X/Z treated as 0, uninitialized registers, width truncation, blocking vs nonblocking ordering, async resets and multiple clocks flattened. The LLM _amplifies_ these by finding proofs that exploit them.|Round-trip or netlist equivalence checking|
|**Vacuous theorems**|Unsatisfiable hypotheses (e.g. "reset always high") make anything provable.|Vacuity checks: prove the hypotheses are satisfiable|
|**Wrong spec**|Lean proves the RTL does _what is written_, not _what is intended_.|Independent spec plus a refinement proof|
|**Unaudited escapes**|`sorry`, axioms, native evaluation|`#print axioms` gate in CI|

**Rule:** the LLM may write _lemmas_, because the kernel checks them. It must never write or edit _top-level theorem statements_. Humans write or sign off on those.

---

## 3. Proposed architecture: end-to-end trust chain

```
Independent spec (e.g. Sail RISC-V, IEEE-754)
        ⇐  refinement proof (Lean, human-stated theorems)
RTL-level Lean model (readable proofs)
        ≡  equivalence (round-trip or netlist→Lean)
Synthesized netlist (what actually gets fabricated)
```

**Ideas discussed**

1. **Round-trip check.** RTL → Lean → RTL′, then a SAT-based equivalence check (Yosys `eqy`) proves RTL ≡ RTL′. A translator bug then slips through only if both directions make matching mistakes.
2. **Verify the IR that synthesis consumes** (Yosys RTLIL, FIRRTL/CIRCT). You trust one small semantics instead of a full SystemVerilog frontend, and you prove the thing that is actually built.
3. **Verify against the netlist.** Gate-level semantics are trivial (gates and flops), so a netlist → Lean translator is tiny and easy to trust. Proving properties directly on netlists is painful, so prove at the RTL level and then show RTL model ≡ netlist (or use standard logic equivalence checking: Formality, Conformal, `eqy`).
4. **Build gate.** No bitstream or tapeout unless all of these pass:
    - the proofs compile
    - `#print axioms` is clean
    - equivalence holds

---

## 4. LLM vs purely heuristic proving

**Position:** removing the LLM doesn't improve _soundness_, because it was never in the trusted base. It changes _proof coverage_ and _reproducibility_.

**Heuristics work well for** fixed-width, finite-state RTL (FIFOs, FSMs, CRCs, PWM):

- bit-blasting to SAT (Lean `bv_decide`, which checks the solver's LRAT certificate)
- k-induction and IC3/PDR for unbounded proofs
- `simp`, `omega` and `decide` for per-module lemmas

**Heuristics run out on:**

- parametric designs (all depths N)
- arithmetic (multipliers and dividers are hard for SAT)
- refinement against an ISA spec (pipeline ↔ architectural-state invariants)

On those, the realistic alternative to an LLM is a human, not a better heuristic.

**Recommended split**

1. **Offline:** heuristics first. The LLM or a human acts as an untrusted proposer for the remaining goals.
2. **Commit** the proofs as source files next to the RTL.
3. **Build time:** deterministic replay (kernel, axiom audit, equivalence check), with no model in the loop. This matters for certification regimes such as DO-254 and ISO 26262.

**Caveat:** `bv_decide` and `native_decide` trust Lean's compiled evaluator. A strict build would ban or flag them.

---

## 5. Why Lean instead of testbenches (or model checkers)?

**vs testbenches**

- **Coverage.** A 64-bit adder has 2¹²⁸ input pairs. Testbenches sample; proofs cover every input and every reachable state. The Pentium FDIV bug was a few missing lookup-table entries that random tests missed.
- **Explicit specs.** A testbench reference model is just more code that can share the design's mistakes. Proofs force the spec and its assumptions to be stated.

**vs model checkers (JasperGold, SymbiYosys)**

These already give exhaustive coverage automatically. Lean adds:

- **parametric proofs** (all widths and depths)
- **mathematical specs** (IEEE-754, ISA semantics, transfer functions)
- **compositional, reusable lemmas**
- **a tiny trusted kernel** instead of trusting a large commercial tool

**Cost:** far more effort, plus the translator gap. Lean pays off for high-value blocks (FPUs, crypto, ISA compliance). Simulation plus model checking covers the rest.

**Reference examples**

- **Jolt-QED:** generates Lean from Jolt's Rust bytecode expander and proves 51 of 58 expansions equivalent to RISC-V instructions, against LeanRV64D (derived from Sail). This is the independent-spec pattern done right.
- **CktFormalizer:** an LLM writes Lean HDL, Lean type-checks it, it is extracted to SystemVerilog, and it goes through simulation, synthesis and P&R. It uses Yosys equivalence checking for extraction. This is essentially the Lean → RTL idea.

---

## 6. Main idea: Lean as an HDL plus a "mathlib for hardware"

**Concept:** write hardware _in_ Lean. Prove each component against an **independent, official spec** (not against itself). Grow a reusable library of pre-verified components that slot into new designs.

**What already exists**

- [Sparkle HDL](https://github.com/Verilean/sparkle): a Clash-style Lean 4 HDL that emits SystemVerilog. For some supported circuit shapes it produces a kernel-checked theorem that the synthesized IR matches the Lean definition.
- CktFormalizer's Lean HDL, with Yosys equivalence checking.
- Kami (Coq), modular verified hardware, and Bourgeat et al.'s composable proofs of cache-coherence protocols (CPP '26).

→ The open contribution is the **spec-anchored, reusable component library**, not the HDL itself.

**Research challenges**

1. **Composition (the core problem).** Hardware composes through timing and handshakes. Each component needs an interface contract, e.g. "if inputs obey valid/ready, outputs obey valid/ready, match the spec, and have latency ≤ k". Connecting components should then give an end-to-end theorem with little or no extra proof.
2. **One spec, many implementations.** Ripple-carry, carry-lookahead and Kogge-Stone adders can all be proven equal to `BitVec.add`, so designers can swap them for PPA without re-proving anything upstream.
3. **Spec sources.** Official specs exist only for some domains: RISC-V Sail / LeanRV64D, IEEE-754, FIPS crypto, AMBA. Other components need community-reviewed specs, like mathlib definitions.
4. **PPA cost.** Verified designs tend to be slower. Vericert came in about 1.6× slower than unoptimized Bambu and 3.6× slower than optimized Bambu. Report this honestly.
5. **Extraction gap.** Emitted SystemVerilog needs a verified emitter or an equivalence check.

**A realistic first paper**

1. Arithmetic family: three adders and two multipliers, each proven against `BitVec`.
2. Handshaked components: FIFO, arbiter and skid buffer, each with an interface contract.
3. Composition demo: a small datapath whose end-to-end theorem follows from the component contracts.
4. Evaluation: PPA against hand-written RTL, and proof effort per component.
5. Build on Sparkle rather than a new HDL.

---

## 7. Publication strategy

**Is it publishable?** Yes. An empirical paper is stronger; a purely logical argument fits a workshop or position paper, and carries more weight if the trust-chain composition is itself formalized in Lean.

**Novelty warning:** the area got crowded in 2026 (Rtl2lean, CircuitProver, InfiniVerif, AI with Authority, CktFormalizer). "Add equivalence checking" alone is not novel.

**Gap to target: measuring the trust gap** in LLM-assisted hardware proofs.

1. **Fault injection.** Seed realistic semantic bugs into an RTL → Lean translator (X → 0, truncation, nonblocking ordering, reset handling).
2. **Measure exploitation.** Count how often the prover produces kernel-checked proofs of properties that are false on the real RTL.
3. **LLM vs heuristic.** Run the same benchmarks with the LLM loop and with `bv_decide`/k-induction. Compare proof rate, false-proof rate and how often each exploits a translator bug.
4. **Detection.** Show how many false proofs round-trip equivalence, vacuity checks and axiom audits catch, and report what still slips through.
5. **Scale.** Use a larger benchmark than Rtl2lean's six designs.

**Venues**

- **Formal methods:** FMCAD, CAV, CPP
- **EDA:** DAC, ICCAD, DATE
- **ML for EDA:** MLCAD
- **Workshop:** LATTE

Post on arXiv first.

---

## 8. People to approach

### IIT Bombay

|Person|Dept|Fit|
|---|---|---|
|**Prof. Supratik Chakraborty**|CSE|PI at the Centre for Formal Design and Verification of Software; PhD under David Dill; hardware and software verification. Best fit for the trust-chain work.|
|**Prof. Virendra Singh**|EE/CSE|Formal methods and VLSI testing and verification. Bridges EE and formal methods.|
|**Prof. Ashutosh Gupta**|CSE|Model checking and decision procedures. Fit for the LLM vs heuristics study.|
|Prof. Maryam Shojaei Baghini|EE|Analog/mixed-signal and sensor circuits. Better fit for the Lean circuit-theory thread.|
|Prof. Udayan Ganguly|EE|Memory and neuromorphic devices; SemiX PI. Institutional connector rather than technical advisor.|

**Approach:** talk to your MeLoDe PI first and pitch it as a co-advised project. Bring a one-page pitch and a small prototype result.

### International

|Person|Institution|Fit|
|---|---|---|
|**Tobias Grosser**|Cambridge|Lean-MLIR, `bv_decide`, bitvector decision procedures; MLIR `comb` dialect. Closest to the "verify the IR" idea.|
|**Thomas Bourgeat**|EPFL (VCA Lab)|Verified processors and accelerators, composable hardware proofs; recruiting PhD students and postdocs.|
|**John Wickerson**|Imperial|Verifying hardware design tools; Vericert; mechanized equivalence checking.|
|**Magnus Myreen**|Chalmers|Proof-producing Verilog generator and Lutsig verified synthesis (HOL4).|
|**Adam Chlipala**|MIT|Kami; modular hardware verification in Coq.|
|**Kroening, Vizel et al.**|(Large Lemma Miners authors)|LLMs for hardware induction proofs. Directly relevant to the LLM vs heuristics experiment.|
|**Mark Greenstreet**|UBC|Analog/mixed-signal verification, theorem proving with polynomials and ODEs. Best fit for formalizing circuit theory.|
|Alan Hu|UBC|Hardware formal verification; now listed as Professor Emeritus.|

**Routes in:** a short, specific email with a small result attached. For UBC, look at Mitacs Globalink internships.

---

## 9. Reading list

**Priority (read first): 1, 5, 6, 13**

### LLM + Lean for hardware

1. Rtl2lean: [arXiv 2607.16855](https://arxiv.org/abs/2607.16855)
2. CircuitProver: deterministic Chisel → Lean with a reusable proof library. [arXiv 2607.27259](https://arxiv.org/pdf/2607.27259)
3. InfiniVerif: closing the trust gap in agentic hardware design. [NeurIPS 2026](https://neurips.cc/virtual/2026/161609)
4. Large Lemma Miners: can LLMs do induction proofs for hardware? [arXiv 2511.02521](https://arxiv.org/abs/2511.02521) / IJCAI 2026

### The trust gap

5. Formalization gaming: LLMs exploiting the gap between valid proofs and faithful translations. [arXiv 2604.19459](https://arxiv.org/html/2604.19459)
6. Trust ledger for C → Lean autoformalization; silently incorrect translations. [arXiv 2609.38237](https://arxiv.org/pdf/2609.38237)
7. AI with Authority, from Application to Silicon: a three-checker chain from spec to netlist. [arXiv 2608.21356](https://arxiv.org/pdf/2608.21356)
8. Formally verified floating point in ARCH HDL: shared-IR renderer trust. [arXiv 2607.23715](https://arxiv.org/pdf/2607.23715)

### Foundations

9. Böving et al., _Interactive bitvector reasoning using verified bit-blasting_ (`bv_decide`), OOPSLA '25
10. Lean-MLIR: [Verifying Peephole Rewriting in SSA Compiler IRs (ITP 2024)](https://arxiv.org/pdf/2407.03685); [Certified Decision Procedures for Width-Independent Bitvector Predicates (OOPSLA 2025)](https://2025.splashcon.org/details/OOPSLA/170/Certified-Decision-Procedures-for-Width-Independent-Bitvector-Predicates)
11. [Lutsig: A Verified Verilog Compiler (CPP 2021)](https://www.doc.ic.ac.uk/~aloow/papers/cpp2021.pdf); [Vericert: Formal Verification of HLS (OOPSLA 2021)](https://www.cl.cam.ac.uk/~jpw48/papers/vericert_oopsla21.pdf)
12. [Towards mechanized verification of Verilog equivalence checking (LATTE '25)](https://capra.cs.cornell.edu/latte25/paper/9.pdf)

### Lean as HDL and component libraries

- [CktFormalizer: autoformalization of natural language into circuit representations](https://arxiv.org/pdf/2605.07782)
- [Sparkle HDL](https://github.com/Verilean/sparkle)
- [Towards Composable Proofs of Cache Coherence Protocols (CPP '26)](https://vca.epfl.ch/papers/cpp26_tcp.pdf)

### Circuit theory in Lean

13. [Towards a Formalised Framework for Analog Electronics and Circuit Theory (Lean 4)](https://arxiv.org/pdf/2611.31159). Check for overlap with your own circuit-theory conversation.
14. [Peng & Greenstreet, AMS verification with theorem proving and SMT](https://www.cs.ubc.ca/~yanpeng/abstracts/FAC2014.pdf)

### Same pattern in zkVMs and bytecode

15. [Jolt-QED: formally verifying bytecode expansions in Lean](https://eprint.iacr.org/2026/2157)
16. [Verifying Jolt zkVM lookup semantics](https://eprint.iacr.org/2024/1841)
17. [EQUIVM: foundational refinement proofs for EVM bytecode](https://arxiv.org/pdf/2607.26306)

---

## 10. Next steps

1. Read the priority papers (1, 5, 6, 13).
2. Build a small prototype: seed one semantic bug (e.g. X → 0) into a translator and show a kernel-checked proof of a property that is false on the RTL.
3. Write a one-page pitch: the gap, the fault-injection study, the component-library vision.
4. Talk to your MeLoDe PI, then email Prof. Chakraborty or Prof. Singh at IITB.
5. Reach out internationally (Grosser, Bourgeat, Wickerson; Greenstreet for circuit theory) with the prototype result.
6. Explore Sparkle HDL as the base for the verified-component library.