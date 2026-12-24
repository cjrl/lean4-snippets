;;; lean4-snippets-test.el --- Tests for lean4-snippets -*- lexical-binding: t -*-

;;; Commentary:

;; Run with `make test', which runs them with each Lean major mode.
;; What each snippet expands to is in test/expected/, which `make lean'
;; compiles with Lean and `make expected' writes.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'company)
(require (if (eq lean4-snippets-test-lean-mode 'nael) 'nael 'lean4-mode))
(require 'lean4-snippets)

(setq yas-verbosity 0)

(defconst lean4-snippets-test-expected
  (expand-file-name "test/expected" lean4-snippets-test-root)
  "Where the expected expansions are.")

(defconst lean4-snippets-test-cases
  (let ((goal "example (a : Nat) : a = a := by\n  ")
        (both "example (p : Prop) : p ∧ p := by\n  constructor\n  · "))
    `(("theorem" "theorem‸")
      ("theorem-modifiers" "@[simp] private theorem‸")
      ("theorem-between" "example : True := trivial\n\ntheorem‸\n\nexample : True := trivial\n")
      ("lemma" "import Mathlib.Tactic.Lemma\n\nlemma‸")
      ("example" "example‸")
      ("def" "def‸")
      ("def-noncomputable" "noncomputable def‸")
      ("abbrev" "abbrev‸")
      ("instance" "instance‸")
      ("structure" "structure‸")
      ("class" "class‸")
      ("inductive" "inductive‸")
      ("namespace" "namespace‸")
      ("section" "section‸")
      ("mutual" "mutual‸")
      ("have" ,(concat goal "have‸"))
      ("have-more" ,(concat goal "have‸\n  rfl\n"))
      ("have-more-comment" ,(concat goal "have‸\n\n  -- A comment.\n  rfl\n"))
      ("have-bullet" ,(concat both "have‸\n  · sorry\n"))
      ("have-bullet-more" ,(concat both "have‸\n    sorry\n  · sorry\n"))
      ("have-by" "example (a : Nat) : a = a := by have‸")
      ("have-term" "example (a : Nat) : a = a :=\n  have‸")
      ("have-next-command" ,(concat goal "have‸\n\nexample : True := trivial\n"))
      ("obtain" ,(concat goal "obtain‸"))
      ("obtain-more" ,(concat goal "obtain‸\n  rfl\n"))
      ("suffices" ,(concat goal "suffices‸"))
      ("suffices-term" "example (a : Nat) : a = a :=\n  suffices‸")
      ("by_cases" ,(concat goal "by_cases‸"))
      ("by_cases-more" ,(concat goal "by_cases‸\n  rfl\n"))
      ("by_cases-bullet" ,(concat both "by_cases‸\n  · sorry\n"))
      ("if" ,(concat goal "if‸"))
      ("if-term" "def f (a : Nat) : Nat :=\n  if‸")
      ("fun" "def f : Nat → Nat :=\n  fun‸")
      ("for" "def f : IO Unit := do\n  for‸")
      ("match" "def f (n : Nat) : Nat :=\n  match‸")
      ("match-tactic" "example (n : Nat) : n = n := by\n  match‸")
      ("induction" "example (n : Nat) : n = n := by\n  induction‸")
      ("cases" "example (p q : Prop) (h : p ∨ q) : q ∨ p := by\n  cases‸")
      ("constructor" "example (p q : Prop) : p ∧ q := by\n  constructor‸")
      ("calc" "example (a b : Nat) : a = b := by\n  calc‸")))
  "Snippets and where to expand them: (NAME TEXT), with ‸ after the key.")

(defmacro lean4-snippets-test-with (text &rest body)
  "Run BODY in a Lean buffer holding TEXT, with point at its ‸."
  (declare (indent 1) (debug t))
  `(let ((buf (generate-new-buffer "test.lean")))
     (unwind-protect
         (save-window-excursion
           (switch-to-buffer buf)
           (delay-mode-hooks (funcall lean4-snippets-test-major-mode))
           (yas-minor-mode 1)
           (insert ,text)
           (goto-char (point-min))
           (when (search-forward "‸" nil t) (delete-char -1))
           ,@body)
       (kill-buffer buf))))

(defun lean4-snippets-test-text ()
  "Return the buffer's text, ending in one newline."
  (concat (string-trim-right (substring-no-properties (buffer-string))) "\n"))

(defun lean4-snippets-test-expand (text)
  "Return TEXT after expanding its snippet and leaving all fields as they are."
  (lean4-snippets-test-with text
    (let ((yas-fallback-behavior 'return-nil)) (yas-expand))
    (let ((n 0))
      (while (and (yas-active-snippets (point-min) (point-max)) (< (cl-incf n) 20))
        (yas-next-field)))
    (lean4-snippets-test-text)))

(defun lean4-snippets-test-file (name)
  "Return the file with the expected expansion of the case NAME."
  (expand-file-name (concat name ".lean") lean4-snippets-test-expected))

(defun lean4-snippets-test-record ()
  "Write the expected expansions."
  (make-directory lean4-snippets-test-expected t)
  (mapc #'delete-file (directory-files lean4-snippets-test-expected t "\\.lean\\'"))
  (pcase-dolist (`(,name ,text) lean4-snippets-test-cases)
    (let ((coding-system-for-write 'utf-8-unix))
      (write-region (lean4-snippets-test-expand text) nil
                    (lean4-snippets-test-file name) nil 'silent))))

(ert-deftest lean4-snippets-test-expansions ()
  (pcase-dolist (`(,name ,text) lean4-snippets-test-cases)
    (ert-info (name :prefix "Case: ")
      (should (equal (lean4-snippets-test-expand text)
                     (with-temp-buffer
                       (insert-file-contents (lean4-snippets-test-file name))
                       (buffer-string)))))))

(ert-deftest lean4-snippets-test-all-covered ()
  "Every snippet has a case, so that `make lean' checks it."
  (dolist (key (directory-files (expand-file-name "snippets/lean4-mode" lean4-snippets-test-root)
                                nil "\\`[^.]"))
    (should (assoc key lean4-snippets-test-cases))))

(ert-deftest lean4-snippets-test-elsewhere ()
  "Keywords elsewhere are left alone."
  (dolist (text '("-- theorem‸" "/- \ntheorem‸\n-/" "theorem‸ foo : True := trivial"
                  "example : p := by\n  exact have‸" "#check theorem‸" "have‸"
                  "  simp at h theorem‸" "mytheorem‸" "example : p := by\n  /- have‸ -/"
                  "def s := \"\n  have‸\n\"" "deriving instance‸"))
    (ert-info (text)
      (should (equal (lean4-snippets-test-expand text)
                     (concat (string-trim-right (string-replace "‸" "" text)) "\n"))))))

(defun lean4-snippets-test-type (&rest keys)
  "Type KEYS in turn, as keyboard macros."
  (dolist (key keys) (execute-kbd-macro (kbd key))))

(ert-deftest lean4-snippets-test-fields ()
  "Typing replaces each field, the last one too."
  (lean4-snippets-test-with "theorem‸"
    (lean4-snippets-test-type "TAB" "foo" "TAB" "p" "TAB" "rfl" "TAB")
    (should (equal (lean4-snippets-test-text) "theorem foo : p := by\n  rfl\n"))
    (should-not (yas-active-snippets (point-min) (point-max)))))

(ert-deftest lean4-snippets-test-mirror ()
  (lean4-snippets-test-with "namespace‸"
    (lean4-snippets-test-type "TAB" "Foo")
    (should (string-suffix-p "end Foo\n" (lean4-snippets-test-text)))))

(ert-deftest lean4-snippets-test-nested ()
  "A snippet expands in the field of another, which then goes on."
  (lean4-snippets-test-with "theorem‸"
    (lean4-snippets-test-type "TAB" "foo" "TAB" "p" "TAB" "have" "TAB" "h" "TAB" "q" "TAB"
                              "simp" "TAB" "TAB")
    (should (equal (lean4-snippets-test-text)
                   "theorem foo : p := by\n  have h : q := by\n    simp\n  sorry\n"))
    (should-not (yas-active-snippets (point-min) (point-max)))))

(ert-deftest lean4-snippets-test-company-tab ()
  "TAB tries snippets before company's popup, in Lean buffers only."
  (let ((global company-active-map))
    (lean4-snippets-test-with "theorem‸"
      (company-mode 1)
      (dolist (key (list (kbd "TAB") [tab]))
        (should (eq (lookup-key company-active-map key) 'lean4-snippets-tab)))
      (lean4-snippets-tab)
      (should (string-prefix-p "theorem name :" (buffer-string)))
      (should (eq (lookup-key company-active-map (kbd "TAB")) 'lean4-snippets-tab)))
    (lean4-snippets-test-with "Nat.succ‸"
      (company-mode 1)
      (should (eq (lookup-key company-active-map (kbd "TAB"))
                  (lookup-key global (kbd "TAB"))))
      (should (eq (lookup-key company-active-map (kbd "RET"))
                  (lookup-key global (kbd "RET")))))
    (with-temp-buffer
      (company-mode 1)
      (should (eq company-active-map global)))
    (let ((lean4-snippets-company-tab nil))
      (lean4-snippets-test-with "theorem‸"
        (company-mode 1)
        (should (eq company-active-map global))))))

;;; lean4-snippets-test.el ends here
