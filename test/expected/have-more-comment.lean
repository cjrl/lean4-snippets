example (a : Nat) : a = a := by
  have h : (sorry : Prop) := by
    sorry

  -- A comment.
  rfl
