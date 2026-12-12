namespace Gates

-- A gate is a Boolean function.
def NOT  (a : Bool)   : Bool := !a
def AND  (a b : Bool) : Bool := a && b
def OR   (a b : Bool) : Bool := a || b
def XOR  (a b : Bool) : Bool := a != b
def NAND (a b : Bool) : Bool := NOT (AND a b)
def NOR  (a b : Bool) : Bool := NOT (OR a b)

-- Truth tables (all four input rows).
theorem and_table  : AND false false = false ∧ AND false true = false ∧
                     AND true false = false  ∧ AND true true = true := by decide
theorem nand_table : NAND false false = true ∧ NAND false true = true ∧
                     NAND true false = true  ∧ NAND true true = false := by decide

-- Algebraic laws, proven for every input.
theorem and_comm   : ∀ a b, AND a b = AND b a := by decide
theorem and_assoc  : ∀ a b c, AND (AND a b) c = AND a (AND b c) := by decide
theorem not_not    : ∀ a, NOT (NOT a) = a := by decide
theorem de_morgan  : ∀ a b, NAND a b = OR (NOT a) (NOT b) := by decide

-- NAND is universal: every other gate can be built from it.
theorem not_nand : ∀ a,   NOT a   = NAND a a := by decide
theorem and_nand : ∀ a b, AND a b = NAND (NAND a b) (NAND a b) := by decide
theorem or_nand  : ∀ a b, OR a b  = NAND (NAND a a) (NAND b b) := by decide
theorem xor_nand : ∀ a b, XOR a b =
    let n := NAND a b; NAND (NAND a n) (NAND b n) := by decide

end Gates
