# LEAN4verification

> **Note:** This README and the notes and proposals in this repository are AI generated. They are working drafts and have not been fully reviewed. Check claims, citations and code against the original sources before relying on them.

Research notes and early work on using the **Lean 4** theorem prover to formally verify hardware, both digital (RTL) and analog circuits.

## Contents

### Notes and proposals

| File | Description |
| --- | --- |
| [RTL to Lean Verification - Discussion Notes.md](RTL%20to%20Lean%20Verification%20-%20Discussion%20Notes.md) | Compiled discussion notes. Starts from the Rtl2lean paper, looks at where trust actually lives in RTL-to-Lean flows, and proposes an end-to-end trust chain. Also covers publication strategy, a reading list and next steps. |
| [Proposal - Proof-Gated Lean to RTL Compiler.md](Proposal%20-%20Proof-Gated%20Lean%20to%20RTL%20Compiler.md) | Draft proposal for a hardware compiler where a design only compiles once its contracts are proven in Lean. The RTL is then emitted and checked for equivalence with Yosys/`eqy`. |
| [Proposal - Formally Verified Analog Building Blocks in Lean 4.md](Proposal%20-%20Formally%20Verified%20Analog%20Building%20Blocks%20in%20Lean%204.md) | Draft proposal for a library of *conditional approximation lemmas* for analog design, such as the dominant pole and Miller's approximation, each with explicit validity conditions and error bounds. |
| [Formal Verification of Analog Circuits & Digitized Circuit Theory in Lean 4.md](Formal%20Verification%20of%20Analog%20Circuits%20%26%20Digitized%20Circuit%20Theory%20in%20Lean%204.md) | Background overview of Lean 4 and how it applies to analog verification and circuit theory, with a learning roadmap. |

### Reference papers

| File | Paper |
| --- | --- |
| `2607.16855v1.pdf` | Lyu et al., *Rtl2lean: Automated RTL-to-Lean Translation with Hierarchical Theorem Generation and Lemma Reuse* |
| `2611.31159v1.pdf` | Zhang, *Towards a Formalised Framework for Analog Electronics and Circuit Theory* |
| `2605.07782v4.pdf` | Xiong et al., *CktFormalizer: Autoformalization of Natural Language into Circuit Representations* |
| `2026-2157.pdf` | Biswas, Dao, Ross and Thaler, *Jolt-QED: Formally Verifying Bytecode Expansions in Lean* |

These papers are the work of their authors and are included here for reference only.

### Lean project

[`DigitalVerification/`](DigitalVerification/) is a Lake project, currently a template, for the digital verification work. It uses Lean `v4.37.0-rc2` and Mathlib.

```sh
cd DigitalVerification
lake exe cache get   # download prebuilt Mathlib
lake build
```

## License

[MIT](LICENSE)
