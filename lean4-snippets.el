;;; lean4-snippets.el --- Snippets that leave valid Lean 4 code -*- lexical-binding: t -*-

;; Copyright (C) 2026 Christopher J. R. Lloyd

;; Author: Christopher J. R. Lloyd
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1") (yasnippet "0.14.0"))
;; Keywords: languages, convenience, abbrev
;; URL: https://github.com/cjrl/lean4-snippets
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Type a Lean keyword such as `theorem' or `have' and press TAB to get
;; the whole structure, with `sorry' wherever something is still to be
;; written, so that Lean accepts the file at once.  TAB goes on to the
;; next part to fill in.
;;
;; The snippets are yasnippets, in the directory snippets/, and work in
;; `lean4-mode' and `nael-mode'.  Turn on yasnippet to use them:
;;
;;     (yas-global-mode 1)
;;
;; README.md lists them.

;;; Code:

(require 'yasnippet)

(defgroup lean4-snippets nil
  "Snippets that leave valid Lean 4 code."
  :group 'yasnippet
  :prefix "lean4-snippets-")

(defcustom lean4-snippets-company-tab t
  "Whether TAB tries snippets first while company's popup is open.
Otherwise the popup, which is often open once a keyword is typed, takes
the TAB.  This only affects Lean buffers.  Set it before opening them."
  :type 'boolean)

(defvar company-active-map)

(defconst lean4-snippets--directory
  (expand-file-name "snippets" (file-name-directory (or load-file-name buffer-file-name)))
  "The directory of the snippets.")

(defconst lean4-snippets--modes '(lean4-mode nael-mode)
  "The Lean major modes.")

;;;; Where a snippet may start

(defconst lean4-snippets--key-chars "a-z_"
  "The characters of the snippets' keys, for `skip-chars-backward'.")

(defconst lean4-snippets--modifiers-regexp
  (rx bos (* blank)
      (* "@[" (* (not "]")) "]" (* blank))
      (* (or "private" "protected" "public" "noncomputable" "partial" "unsafe"
             "nonrec" "scoped" "local")
         (+ blank))
      eos)
  "Matches what may stand on the line before a command's keyword.")

(defconst lean4-snippets--step-regexp
  (rx (or (seq bos (+ blank) (* (or "·" ".") (+ blank)))
          (seq (or bol blank) (or "by" "do" "then" "else") (+ blank))
          (seq (or ":=" "=>" "↦" ";") (+ blank)))
      eos)
  "Matches what may stand on the line before a tactic or term.")

(defun lean4-snippets--before-key-p (regexp)
  "Whether REGEXP matches the line up to the key that ends at point.
Nil if code follows the key on its line, or in a comment or string."
  (save-excursion
    (save-restriction
      ;; Yasnippet narrows to the field when expanding inside one.
      (widen)
      (and (looking-at-p "[ \t]*$")
           (progn (skip-chars-backward lean4-snippets--key-chars)
                  (string-match-p regexp (buffer-substring-no-properties
                                          (line-beginning-position) (point))))
           (let ((state (syntax-ppss)))
             (not (or (nth 3 state) (nth 4 state))))))))

(defun lean4-snippets-command-p ()
  "Whether the snippet key at point is where a command can start."
  (lean4-snippets--before-key-p lean4-snippets--modifiers-regexp))

(defun lean4-snippets-step-p ()
  "Whether the snippet key at point is where a tactic or term can start."
  (lean4-snippets--before-key-p lean4-snippets--step-regexp))

;;;; The rest of a block

(defvar lean4-snippets--more nil
  "Whether the block goes on after the step being inserted.
Snippets bind it with `lean4-snippets-more-p' in their expand-env, which
is evaluated while the buffer is still as it was.")

(defun lean4-snippets-more-p ()
  "Whether another step follows, in the block of the step at point."
  (save-excursion
    (save-restriction
      (widen)
      (skip-chars-backward lean4-snippets--key-chars)
      (let ((column (current-column)))
        (forward-line 1)
        (and (bolp)
             (progn (forward-comment (buffer-size))
                    (skip-chars-forward " \t\n")
                    (not (eobp)))
             (= (current-column) column))))))

(defun lean4-snippets-rest (&optional text)
  "Return TEXT, or a line with `sorry', to finish the block.
Return nothing if the block goes on below: the steps there finish it."
  (if lean4-snippets--more "" (or text "\nsorry")))

;;;; TAB

(defun lean4-snippets--tab (_command)
  "Return what TAB runs while company's popup is open.
A snippet comes first, then the next field, then company's own command."
  (if (or (yas-maybe-expand-abbrev-key-filter t)
          (and (yas-active-snippets) (yas-current-field)))
      #'lean4-snippets-tab
    (lookup-key (keymap-parent company-active-map) (kbd "TAB"))))

(defun lean4-snippets-tab ()
  "Close company's popup, then expand a snippet or go to the next field."
  (interactive)
  (when (fboundp 'company-abort) (company-abort))
  (if (and (yas-active-snippets) (yas-current-field))
      (yas-next-field-or-maybe-expand)
    (yas-expand)))

(defun lean4-snippets--setup-company ()
  "Let TAB try snippets first in company's popup, in this Lean buffer."
  (when (and lean4-snippets-company-tab
             (apply #'derived-mode-p lean4-snippets--modes)
             (boundp 'company-active-map)
             (not (local-variable-p 'company-active-map)))
    (let ((map (make-sparse-keymap))
          (tab '(menu-item "" lean4-snippets-tab :filter lean4-snippets--tab)))
      (set-keymap-parent map company-active-map)
      (define-key map (kbd "TAB") tab)
      ;; Company binds the function key too.
      (define-key map [tab] tab)
      (setq-local company-active-map map))))

(defun lean4-snippets--setup ()
  "Let snippets expand inside the fields of others, in Lean buffers."
  (when (apply #'derived-mode-p lean4-snippets--modes)
    (setq-local yas-triggers-in-field t)))

;;;; Loading

(defun lean4-snippets--initialize ()
  "Make the snippets available to yasnippet, in buffers already open too."
  (add-to-list 'yas-snippet-dirs 'lean4-snippets--directory t)
  (yas-load-directory lean4-snippets--directory t)
  (add-hook 'yas-minor-mode-hook #'lean4-snippets--setup)
  (add-hook 'company-mode-hook #'lean4-snippets--setup-company)
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when (bound-and-true-p yas-minor-mode) (lean4-snippets--setup))
      (when (bound-and-true-p company-mode) (lean4-snippets--setup-company)))))

(lean4-snippets--initialize)

;; An installed package loads itself along with yasnippet.
;;;###autoload (with-eval-after-load 'yasnippet (require 'lean4-snippets))

(provide 'lean4-snippets)
;;; lean4-snippets.el ends here
