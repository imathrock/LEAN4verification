# Proposal: Conditional Approximation Lemmas for Analog Design in Lean 4

#### AI generated

_Draft for discussion with Prof. Maryam Shojaei Baghini (EE, IIT Bombay) · December 2026 · Revised after Prof. Baghini's feedback_

---

## 1. Problem

Analog design runs on approximations: Miller's approximation, the dominant-pole estimate, "g_m·r_o ≫ 1", "the device stays in saturation". Each is valid **only under conditions**. Those conditions are usually written informally ("≫", "sufficiently large") and are not checked when a circuit is resized. A result that held for one set of element values can quietly stop holding for another. The designer finds out from SPICE, or from silicon.

Textbooks such as Razavi's _Design of Analog CMOS Integrated Circuits_ already present these results as **lemmas**: working results with conditions attached, not universal truths. This proposal takes that view seriously and makes the conditions explicit, precise and machine-checked.

## 2. Idea

Formalise the analysis results of analog design in **Lean 4** as **conditional lemmas**. Each lemma has three parts:

1. **Model assumptions**, such as the small-signal model and the operating region (for example, saturation: V_DS ≥ V_GS − V_TH).
2. **A validity condition** that turns the informal "≫" into a numeric threshold.
3. **A conclusion with an error bound**, stating how far the approximation can be from the exact result within the model.

A lemma is not tied to particular element values. It holds for **every** set of values that satisfies its conditions. When values change, the conditions are checked again. If they fail, Lean refuses to apply the lemma, which tells the designer: _you have left the region where this approximation is valid._

**Example: the dominant-pole lemma.** A two-stage op-amp has denominator D(s) = 1 + b·s + a·s². Define the separation ratio x = a/b². The exact dominant pole satisfies −b·p₁ = 1 + x + 2x² + 5x³ + … (the Catalan-number series), so:

```lean
lemma dominant_pole_approx (a b : ℝ) (ha : 0 < a) (hb : 0 < b)
    (hsep : a / b^2 ≤ 1/10) :                     -- "poles far apart", made precise
    |p₁ a b - (-1 / b)| ≤ 2 * (a / b^2) * (1 / b)  -- relative error at most 2x
```

The hypothesis replaces the phrase "assume the poles are far apart". The conclusion says how wrong p₁ ≈ −1/b can be.

## 3. Library structure: three tiers

| Tier | Examples | What it depends on |
|---|---|---|
| **Laws** | KCL, KVL, element equations, MOSFET small-signal model | Nothing (they define the model) |
| **Exact results within the model** | A_v = −G_m·R_out; cascode R_out; Miller's theorem at a single frequency | The model's assumptions only |
| **Approximation lemmas** | Miller with the low-frequency gain; dominant pole; pole splitting; R_out ≈ g_m·r_o² | A precise validity condition plus an error bound |

The first two tiers are needed groundwork. The **third tier is the contribution**. As far as we know, no textbook or tool records approximations together with their validity domain and error bound in a machine-checked form.

## 4. What exists and what's new

- **Zhang & Pong (arXiv 2611.31159, Nov 2026)** formalise an ideal RC low-pass filter in Lean 4: impedances, a two-element series circuit and its transfer function. They do not cover active devices, approximations or stability.
- **Peng & Greenstreet (UBC)** apply theorem proving and SMT to AMS verification, but not as a reusable lemma library and not in Lean.

**New in this project:**

1. Approximation lemmas with precise validity conditions and proven error bounds (tier 3).
2. Operating-region assumptions such as saturation, carried as explicit hypotheses through every result.
3. A **validity checker** for design: given a sizing, report which lemmas apply and what error bound each guarantees. This supports the designer's workflow rather than replacing it.
4. A demonstration that a sizing change **silently breaks a textbook approximation**, that SPICE confirms the break, and that the Lean check rejects it.

## 5. Scope and honest limits

- Results hold **relative to the model**: square-law or small-signal. Fidelity to silicon is checked against SPICE, not proven.
- Large-signal behaviour, noise and BSIM-level models are out of scope for the first phase.
- This is a design aid, not a replacement for simulation. It makes explicit the reasoning designers already do and says when that reasoning stops being valid.
- Because a lemma holds for every value that satisfies its conditions, tolerance and corner guarantees follow from it. They are a consequence of the lemmas, not the headline.

## 6. Plan

| Phase | Approx. duration | Work | Output |
|---|---|---|---|
| 0. Reading + ramp-up | 1–2 months | Razavi Ch. 2, 3, 6 and 10 (see the reading guide below); Lean 4 + Mathlib basics for ℝ, inequalities and polynomials | Working Lean setup; list of target lemmas taken from the book |
| 1. Model layer | 1–2 months | Small-signal element models; node equations for small networks; MOSFET small-signal model with region hypotheses | Tier 1 |
| 2. Low-frequency results | 2 months | G_m·R_out lemma; common-source amplifier with λ; source degeneration; cascode R_out, exact and approximate (conditions like g_m·r_o ≫ 1 made precise) | Tiers 2–3 for gain and output resistance |
| 3. Frequency results | 2–3 months | Miller's theorem and its low-frequency-gain approximation; dominant-pole lemma; pole splitting and phase margin in a two-stage op-amp | Tier 3 for frequency response |
| 4. Validity checker + case study | 2 months | Checker over sizings; a block from Prof. Baghini's work; SPICE comparison inside and outside each lemma's validity region | Paper draft |

**Evaluation:**
- **Error bounds:** proven bounds compared with SPICE-measured error across sizings.
- **Caught breakages:** at least one realistic resizing where a textbook approximation fails and the checker flags it.
- **Effort:** number of lemmas formalised and proof effort per lemma.

**Venues:** DATE or ICCAD for the design-automation angle; ITP/CPP for the library; IEEE TCAS for a circuits audience.

## 7. Immediate next steps

1. Prove `dominant_pole_approx` in Lean. It is small, self-contained and shows the whole idea.
2. Read Razavi Ch. 3 and formalise the G_m·R_out lemma with its conditions.
3. Bring both to Prof. Baghini and ask which block from current lab work would make the best case study.
4. Later: consider contributing to the Zhang & Pong library rather than forking it; Mark Greenstreet (UBC) is a possible external collaborator.

## 8. Link to the digital project

The digital companion, [[Proposal - Proof-Gated Lean to RTL Compiler]], uses the same assume/guarantee style. The two projects meet at data converters, where an analog error bound becomes the input assumption of the digital block that follows it.
