Let's start with some basics on how the translation mechanics would work. 


The Curry-Howard isomorphism states that programs and proofs are the same. Programs can be demonstrated to be holding propositions and can operate on those propositions to then arrive at a conclusion. To convert that into a proof checking methodology what LEAN does is it defined propositions as types from type theory. The link is that the resulting conclusion must have the same type as the initial propositions, If that is true then the program compiles and the proof is true, thus turning proof checking into a simple type and equivalence checker software. If programs and proofs are interchangeable then they are injective. Every proof is a program but every program is not a proof. Each program runs on a computer that is Turing complete. Any bounded and finite computation can be represented as a circuit. Proofs that are finite can be represented as a program and the program can then be represented as a circuit. 

A proof being translated into a circuit means that the circuit is bound to be verified. Observing from the lens of an example:
Say the and gate were to be referred as a theorem. Say we have a function that behaves like an and gate, to prove an and gate we have 2 methods, proof by exhaustive cases and proving AND equivalence using De Morgan's theorem. But what does it mean to prove an and gate? Proving an AND gate falls into 3 contexts:
- Functional equivalence: The AND gate can be made using 2 NAND gates as NAND is a universal gate from which all other gates can be made. 
- Formal Logic and rules of inference in symbolic logic.
- Hardware verification: Checking exhaustively that all cases lead to the truth table of AND. 
The proposed idea is that we can approach circuit design and verification from the lens of writing circuits as proofs rather than the reduced idea of "using LEAN for circuit verification".

The proposed project is a compiler that translates LEAN proofs written for digital circuits into System-Verilog with equivalence checks deterministically. An eventual stretch goal is to compile LEAN directly into a netlist that can then be ported onto an FPGA or an ASIC with the eventual goal of eliminating the need for verification methods such as testbenches and UVMs because as much coverage as they can have, a circuit proven to work means that it has covered all possible cases of inputs and outputs thus eliminating the need for exhaustive verification. An RTL language designed such that compilation is verification. 

---

## Revised chain of thought

The Curry-Howard correspondence states that propositions correspond to types and proofs correspond to programs. A proof of a proposition P is a program whose type is P. LEAN is built on this: a theorem statement is a type, the proof is a term, and checking the proof means checking that the term actually has the stated type. Proof checking is therefore reduced to type checking, done by a small trusted kernel. If the file compiles, the proof is correct.

LEAN is also a programming language. The same file can contain a function, a definition of what that function should do, and a proof that it does it. Functions in LEAN must terminate, so every definition describes a finite computation. Any finite computation on bounded inputs can be represented as a circuit. Combinational logic is a function from input bits to output bits. Sequential logic is a function that computes the next state from the current state and inputs, applied once per clock cycle.

This is where the translation actually happens. The circuit is not the proof, the circuit is the program. The proof is a certificate attached to that program saying it meets its specification. LEAN erases proofs when it compiles, since they carry no computation, so what gets translated into hardware is the definition, and the proof is the guarantee that comes with it. A circuit compiled this way is verified with respect to its specification.

Observing from the lens of an example:
Say we define a function that behaves like an AND gate. "Proving an AND gate" on its own does not mean anything. We prove that a definition meets a specification. For an AND gate the specification is its truth table, and there are three ways of stating that it holds:
- Specification: the output is 1 exactly when both inputs are 1.
- Structural equivalence: an AND built from two NAND gates equals the specification for every input. Since NAND is universal, every gate can be checked this way against a NAND-only implementation.
- Exhaustive checking: the gate has only 4 input combinations, so LEAN can check every one (`decide`). This is a complete proof, not a sample.

For a single gate these all give the same result, and exhaustive checking is enough. The approach is worth something where exhaustive checking stops working. An adder proven correct for every width n, a counter proven correct for every number of clock cycles, or a 64-bit datapath with 2^128 input pairs are all out of reach of testbenches and of brute force, but they are within reach of induction and SAT-backed decision procedures.

The proposed idea is that circuits are written as programs, their correctness is stated as theorems about those programs, and the build does not produce hardware until the theorems are proven. This goes beyond the reduced idea of "using LEAN for circuit verification" after the design is already written.

The proposed project is a compiler that translates hardware definitions written in LEAN into SystemVerilog, and refuses to compile any design whose correctness theorems are not proven. The emitted SystemVerilog is checked against the LEAN definition with a deterministic equivalence check, since the compiler itself is not proven. An eventual stretch goal is to compile LEAN directly into a netlist for an FPGA or an ASIC. The goal is to remove the need for functional testbenches and UVM for components built this way. A testbench samples the input space, and a proof covers all of it, for the properties the specification states. Timing, power, clock domain crossing, and the correctness of the specification itself remain outside the proof, and still need their own flows. An RTL language designed such that compilation is verification.

---

## Mistakes in the original reasoning

**The central mistake**

1. **The proof is not what becomes the circuit.** The original chain was proof → program → circuit. In LEAN the circuit is the definition, and the proof is a certificate about that definition. LEAN erases proofs at compile time because they carry no computation, so there is nothing in a proof to turn into hardware. The correct chain is definition → circuit, with the proof as the guarantee attached to it.

**Curry-Howard and LEAN**

2. **"Programs and proofs are the same."** Curry-Howard is a correspondence, not an identity: propositions correspond to types, and proofs correspond to programs.
3. **"The resulting conclusion must have the same type as the initial propositions."** A proof checks when the term has the type of the theorem statement. The premises do not need to share that type.
4. **"Interchangeable, therefore injective."** "Interchangeable" implies a two-way match, while the next sentence says the relation only goes one way, so the two claims contradict each other. "Injective" is also the wrong term. More accurately, every program is a proof of its own type, and only some of those types are meaningful propositions.
5. **Turing completeness.** What makes circuits possible is that every LEAN function must terminate, so every definition is a finite computation. A Turing-complete language can express computations that never finish, and those cannot become circuits.

**The AND-gate example**

6. **"Proving an AND gate" means nothing on its own.** We prove that a definition meets a specification.
7. **The three contexts collapse into one.** For a single gate, the NAND construction, symbolic logic and exhaustive checking all prove the same statement, and exhaustive checking (`decide`) is already a complete proof. As written, the example accidentally argues that LEAN is unnecessary. The approach only pays off where exhaustive checking fails: designs proven for every bit width n, sequential designs proven for every number of cycles, and datapaths too wide to enumerate.
8. **De Morgan.** It is named as a method of proving AND but never used in the bullet points that follow.

**The claims**

9. **"Translates LEAN proofs into SystemVerilog."** Same issue as mistake 1: what gets translated is the hardware definition.
10. **"Equivalence checks deterministically."** This does not say what is compared with what. It should be: the emitted SystemVerilog is checked against the LEAN definition, because the compiler itself is not proven.
11. **Eliminating testbenches and UVM.** A proof covers every input, but only for the properties the specification states. It says nothing about whether the specification is right, about timing, power or clock domain crossing, about bugs in synthesis tools, or about unverified IP the design connects to. A direct-to-netlist stretch goal also needs synthesis itself to be verified or checked.
12. **Novelty is not positioned.** "Compilation is verification" is not new as a slogan. Kami, Kôika, Lutsig and Sparkle HDL all overlap with it. The contribution has to be stated against them, for example the proof-gated build, SVA-style contracts, or a measured rate of how many proofs close automatically.
13. **Curry-Howard is not evidence that this is possible.** The evidence is a formal semantics for the hardware language in LEAN, proven example designs, and passing equivalence checks against the emitted RTL.
