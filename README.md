# lean4-snippets

[Lean 4](https://lean-lang.org) snippets that leave valid code, for
[yasnippet](https://github.com/joaotavora/yasnippet).

Type a keyword, press TAB, and get the whole structure, with `sorry` wherever
something is still to be written:

```lean
theorem name : (sorry : Prop) := by
  sorry
```

TAB goes to the next part, and typing replaces it. Lean accepts the file from
the start, so its goals and messages stay useful while you fill things in.

It works in any of the Lean 4 major modes:
[leanprover-community/lean4-mode](https://github.com/leanprover-community/lean4-mode),
[cjrl/lean4-mode](https://github.com/cjrl/lean4-mode) and
[nael](https://codeberg.org/mekeor/nael).

> An unofficial package, not affiliated with the Lean, yasnippet or lean4-mode
> projects.

## Setup

You need Emacs 29.1 and yasnippet 0.14 or newer, with `yas-global-mode` or
`yas-minor-mode` on. With straight.el:

```elisp
(use-package lean4-snippets
  :straight (lean4-snippets :type git :host github :repo "cjrl/lean4-snippets"
                            :files ("*.el" "snippets"))
  :after yasnippet)
```

## Snippets

| Where                    | Keywords                                                        |
|--------------------------|-----------------------------------------------------------------|
| Commands                 | `theorem` `lemma` `example` `def` `abbrev` `instance` `structure` `class` `inductive` `namespace` `section` `mutual` |
| Tactics and terms        | `have` `obtain` `suffices` `by_cases` `if` `for` `fun`          |
| Valid once they fit the goal | `induction` `cases` `match` `constructor` `calc`            |

A keyword expands only where it can start a command or a step, with nothing
after it on the line. Modifiers such as `private` or `@[simp]` may come before a
command. Snippets also expand inside the fields of others, so `have` works in
the proof of a `theorem` you just expanded.

`have`, `obtain`, `suffices` and `by_cases` leave a goal still to prove. They
finish it with a `sorry` only when no steps follow, so the proof below stays as
it is:

```lean
example (a : Nat) : a = a := by
  have h : (sorry : Prop) := by
    sorry
  rfl
```

## TAB and company

[Company](https://company-mode.github.io)'s popup is often open once a keyword
is typed, and would take the TAB. In Lean buffers, TAB expands a snippet or goes
to the next field first, and otherwise does what it did. RET still accepts a
completion. Set `lean4-snippets-company-tab` to nil to turn this off. Corfu
isn't handled.

## Limits

- `lemma` needs Mathlib.
- `induction`, `cases` and `match` need the name of something in scope.
  `constructor` assumes two goals, and the last `=` of `calc` has to match the
  goal's relation.
- `if` as a tactic closes the goal, so steps after it are an error.
- `suffices` changes the goal of the steps after it.

## Changing them

Each snippet is a file in [snippets/lean4-mode](snippets/lean4-mode). To replace
one, put a file with the same name and key in `lean4-mode/` in your own snippet
directory (`~/.emacs.d/snippets`), which yasnippet prefers.

## Development

`make` compiles with warnings as errors, runs checkdoc, and runs the tests with
each of the three major modes. `make lint` runs package-lint.

`test/expected/` holds what each snippet expands to. After changing one, run
`make expected` to record it and `make lean` to check that Lean accepts it.
`make lean MATHLIB=~/mathlib4` includes `lemma`.

## License

GPL-3.0-or-later.
