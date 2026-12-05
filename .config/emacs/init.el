;;; init.el --- a minimal Emacs with Vim keys, beside nvim  -*- lexical-binding: t; -*-
;; Small on purpose (after bashbunni's Doom setup, without Doom): evil for Vim keys, vertico,
;; orderless, consult and marginalia for finding, corfu for completion, eglot and tree-sitter
;; (both built in) for code, magit for git, org for notes, to-dos and the work log (~/org). Colours and font from the desktop theme, as every app.
;; Space is the leader, with the same keys as nvim's pickers (SPC f f files, SPC f s grep, ...).
;; Packages install themselves on the first start (from GNU ELPA and MELPA).

;;; Packages
(require 'package)
(setq package-archives '(("gnu" . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")
                         ("melpa" . "https://melpa.org/packages/"))
      use-package-always-ensure t)
(package-initialize)
(unless package-archive-contents (package-refresh-contents))

;;; What Emacs writes: under ~/.local/state/emacs, not beside the files edited
(defvar desktop-emacs-state
  (expand-file-name "emacs/" (or (getenv "XDG_STATE_HOME") "~/.local/state")))
(make-directory (expand-file-name "auto-save/" desktop-emacs-state) t)
(setq custom-file (expand-file-name "custom.el" desktop-emacs-state)
      backup-directory-alist `(("." . ,(expand-file-name "backup/" desktop-emacs-state)))
      auto-save-file-name-transforms `((".*" ,(expand-file-name "auto-save/" desktop-emacs-state) t))
      recentf-save-file (expand-file-name "recentf" desktop-emacs-state)
      savehist-file (expand-file-name "history" desktop-emacs-state)
      save-place-file (expand-file-name "places" desktop-emacs-state)
      project-list-file (expand-file-name "projects" desktop-emacs-state)
      transient-history-file (expand-file-name "transient/history.el" desktop-emacs-state)
      create-lockfiles nil)

;;; Basics
(setq gc-cons-threshold (* 32 1024 1024)
      ring-bell-function #'ignore
      display-line-numbers-type 'relative
      scroll-margin 8
      scroll-conservatively 101
      indent-tabs-mode nil
      tab-width 4
      require-final-newline t
      use-short-answers t
      select-enable-clipboard t
      which-key-idle-delay 0.4)
(global-display-line-numbers-mode 1)
(dolist (mode '(recentf-mode savehist-mode save-place-mode global-auto-revert-mode
                electric-pair-mode which-key-mode pixel-scroll-precision-mode))
  (funcall mode 1))

;;; Vim keys everywhere
(use-package evil
  :init (setq evil-want-keybinding nil   ; evil-collection does the other modes
              evil-want-C-u-scroll t
              evil-want-Y-yank-to-eol t
              evil-undo-system 'undo-redo
              evil-split-window-below t
              evil-vsplit-window-right t)
  :config (evil-mode 1))
(use-package evil-escape                ; jk leaves Insert, as in nvim
  :after evil
  :init (setq evil-escape-key-sequence "jk" evil-escape-delay 0.2)
  :config (evil-escape-mode 1))
;; Splits as nvim's: Ctrl+h/j/k/l move between them (C-h is help elsewhere: here F1), Ctrl+arrows
;; resize by 3
(evil-define-key '(normal motion) 'global
  (kbd "C-h") #'evil-window-left
  (kbd "C-j") #'evil-window-down
  (kbd "C-k") #'evil-window-up
  (kbd "C-l") #'evil-window-right
  (kbd "C-<up>") (lambda () (interactive) (enlarge-window -3))
  (kbd "C-<down>") (lambda () (interactive) (enlarge-window 3))
  (kbd "C-<left>") (lambda () (interactive) (enlarge-window -3 t))
  (kbd "C-<right>") (lambda () (interactive) (enlarge-window 3 t)))
(use-package evil-collection
  :after evil
  :init (setq evil-collection-key-blacklist '("SPC")) ; Space stays the leader everywhere (dired took it)
  :config (evil-collection-init))

;;; Finding: a vertical list, words in any order, descriptions beside, previews
(use-package vertico :init (vertico-mode 1))
(use-package orderless
  :init (setq completion-styles '(orderless basic)
              completion-category-overrides '((file (styles partial-completion)))))
(use-package marginalia :init (marginalia-mode 1))
(use-package consult)

;;; Completion while typing
(use-package corfu
  :init (setq corfu-auto t corfu-auto-delay 0.15 corfu-cycle t)
  (global-corfu-mode 1))

;;; Code: tree-sitter grammars installed when first needed, eglot (LSP) in code buffers
(use-package treesit-auto
  :init (setq treesit-auto-install 'prompt)
  :config (treesit-auto-add-to-auto-mode-alist 'all) (global-treesit-auto-mode 1))
(add-hook 'prog-mode-hook #'eglot-ensure)
(setq eglot-autoshutdown t)
(use-package markdown-mode)             ; the work log is Markdown

;;; Git
(use-package magit)

;;; Org: notes, to-dos and the work log in ~/org (out of the repo). Capture (SPC o c): t a to-do in
;;; inbox.org, l a timestamped work-log entry under today's date in worklog.org, n a note.
(setq org-directory (expand-file-name "~/org/")
      org-default-notes-file (expand-file-name "inbox.org" org-directory)
      org-agenda-files (list org-directory)
      org-startup-indented t
      org-hide-emphasis-markers t
      org-pretty-entities t
      org-ellipsis " ▾"
      org-log-done 'time
      org-todo-keywords '((sequence "TODO(t)" "DOING(d)" "WAITING(w)" "|" "DONE(D)" "CANCELLED(c)"))
      org-capture-templates
      '(("t" "To-do" entry (file "inbox.org") "* TODO %?\n%U\n")
        ("l" "Work log" entry (file+olp+datetree "worklog.org") "* %<%H:%M> %?\n")
        ("n" "Note" entry (file "notes.org") "* %?\n%U\n")))
(make-directory org-directory t)
(use-package evil-org                   ; Vim keys in org and its agenda
  :after org
  :hook (org-mode . evil-org-mode)
  :config (require 'evil-org-agenda) (evil-org-agenda-set-keys))
(defun desktop-emacs-log ()
  "Add to today's work log."
  (interactive)
  (org-capture nil "l"))

;;; The leader: Space, as nvim's (same letters for the same things)
(evil-set-leader '(normal visual motion) (kbd "SPC"))
(defun desktop-emacs-grep-word ()
  "Grep the project for the word under the cursor."
  (interactive)
  (consult-ripgrep nil (thing-at-point 'symbol t)))
(evil-define-key '(normal visual motion) 'global
  (kbd "<leader>ff") #'project-find-file
  (kbd "<leader>fo") #'find-file              ; any file or folder, by path
  (kbd "<leader>pp") #'project-switch-project
  (kbd "<leader>fr") #'consult-recent-file
  (kbd "<leader>fs") #'consult-ripgrep
  (kbd "<leader>fc") #'desktop-emacs-grep-word
  (kbd "<leader>fb") #'consult-buffer
  (kbd "<leader>fh") #'describe-symbol
  (kbd "<leader>/") #'consult-line
  (kbd "<leader>ee") #'dired-jump
  (kbd "<leader>en") (lambda () (interactive) (find-file user-init-file))
  (kbd "<leader>xx") #'consult-flymake
  (kbd "<leader>cs") #'consult-imenu
  (kbd "<leader>ca") #'eglot-code-actions
  (kbd "<leader>cr") #'eglot-rename
  (kbd "<leader>gs") #'magit-status
  (kbd "<leader>gl") #'magit-log-current
  (kbd "<leader>gf") #'magit-log-buffer-file
  (kbd "<leader>gb") #'magit-blame-addition
  (kbd "<leader>sv") #'evil-window-vsplit    ; splits, as nvim's
  (kbd "<leader>sh") #'evil-window-split
  (kbd "<leader>se") #'balance-windows
  (kbd "<leader>sx") #'delete-window
  (kbd "<leader>w") #'save-buffer
  (kbd "<leader>q") #'kill-current-buffer
  (kbd "<leader>tt") (lambda () (interactive) (ansi-term (or (getenv "SHELL") "zsh")))
  (kbd "<leader>oa") #'org-agenda
  (kbd "<leader>oc") #'org-capture
  (kbd "<leader>ol") #'desktop-emacs-log
  (kbd "<leader>oi") (lambda () (interactive) (find-file org-default-notes-file))
  (kbd "<leader>of") (lambda () (interactive) (consult-find org-directory)))

;;; The desktop theme: colours and font from its palette.json, as nvim takes them. theme runs
;;; (desktop-theme-apply) in a running Emacs on a switch.
(defun desktop-theme-apply ()
  "Colour Emacs from the desktop theme's palette.json and set its font collection's monospace."
  (interactive)
  (let ((file (expand-file-name "desktop/theme/palette.json" (or (getenv "XDG_STATE_HOME") "~/.local/state"))))
    (when (file-readable-p file)
      (let* ((p (with-temp-buffer (insert-file-contents file)
                                  (json-parse-buffer :object-type 'alist)))
             (ui (alist-get 'ui p)) (ansi (alist-get 'ansi p))
             (dark (equal (alist-get 'mode p) "dark"))
             (u (lambda (k) (alist-get k ui))) (a (lambda (k) (alist-get k ansi)))
             (fonts (alist-get 'fonts p))
             (mono (alist-get 'mono fonts)) (sans (alist-get 'ui fonts)))
        ;; the font collection's: its monospace for text and code, its interface font for
        ;; proportional text
        (when mono
          (set-face-attribute 'default nil :family mono :height 140)
          (set-face-attribute 'fixed-pitch nil :family mono :height 1.0))
        (when sans (set-face-attribute 'variable-pitch nil :family sans :height 1.0))
        ;; see-through in dark mode, opaque in light (as kitty and nvim)
        (set-frame-parameter nil 'alpha-background (if dark 90 100))
        (setf (alist-get 'alpha-background default-frame-alist) (if dark 90 100))
        (custom-theme-set-faces
         'user
         `(default ((t (:foreground ,(funcall u 'fg) :background ,(funcall u 'bg)))))
         `(cursor ((t (:background ,(funcall u 'primary)))))
         `(region ((t (:background ,(funcall u 'selection)))))
         `(hl-line ((t (:background ,(funcall u 'surface)))))
         `(fringe ((t (:background ,(funcall u 'bg)))))
         `(line-number ((t (:foreground ,(funcall u 'overlay) :background ,(funcall u 'bg)))))
         `(line-number-current-line ((t (:foreground ,(funcall u 'primary) :weight bold))))
         `(mode-line ((t (:foreground ,(funcall u 'fg) :background ,(funcall u 'surface) :box nil))))
         `(mode-line-inactive ((t (:foreground ,(funcall u 'fg_muted) :background ,(funcall u 'bg_alt) :box nil))))
         `(vertical-border ((t (:foreground ,(funcall u 'surface)))))
         `(minibuffer-prompt ((t (:foreground ,(funcall u 'primary) :weight bold))))
         `(link ((t (:foreground ,(funcall u 'primary) :underline t))))
         `(error ((t (:foreground ,(funcall u 'error)))))
         `(warning ((t (:foreground ,(funcall u 'warning)))))
         `(success ((t (:foreground ,(funcall u 'success)))))
         `(shadow ((t (:foreground ,(funcall u 'fg_muted)))))
         `(font-lock-comment-face ((t (:foreground ,(funcall u 'fg_muted) :slant italic))))
         `(font-lock-string-face ((t (:foreground ,(funcall a 'c2)))))
         `(font-lock-keyword-face ((t (:foreground ,(funcall a 'c5)))))
         `(font-lock-function-name-face ((t (:foreground ,(funcall a 'c4)))))
         `(font-lock-type-face ((t (:foreground ,(funcall a 'c3)))))
         `(font-lock-constant-face ((t (:foreground ,(funcall a 'c6)))))
         `(font-lock-number-face ((t (:foreground ,(funcall a 'c3)))))
         `(font-lock-builtin-face ((t (:foreground ,(funcall a 'c6)))))
         `(font-lock-variable-name-face ((t (:foreground ,(funcall u 'fg)))))
         `(font-lock-warning-face ((t (:foreground ,(funcall u 'warning)))))
         `(vertico-current ((t (:background ,(funcall u 'surface)))))
         `(orderless-match-face-0 ((t (:foreground ,(funcall u 'primary) :weight bold))))
         `(corfu-default ((t (:background ,(funcall u 'bg_alt)))))
         `(corfu-current ((t (:background ,(funcall u 'surface)))))
         `(org-level-1 ((t (:foreground ,(funcall a 'c4) :weight bold :height 1.15))))
         `(org-level-2 ((t (:foreground ,(funcall a 'c5) :weight bold))))
         `(org-level-3 ((t (:foreground ,(funcall a 'c6) :weight bold))))
         `(org-level-4 ((t (:foreground ,(funcall a 'c3)))))
         `(org-todo ((t (:foreground ,(funcall u 'error) :weight bold))))
         `(org-done ((t (:foreground ,(funcall u 'success) :weight bold))))
         `(org-headline-done ((t (:foreground ,(funcall u 'fg_muted)))))
         `(org-date ((t (:foreground ,(funcall a 'c6)))))
         `(org-ellipsis ((t (:foreground ,(funcall u 'fg_muted)))))
         `(org-block ((t (:background ,(funcall u 'bg_alt) :extend t))))
         `(org-code ((t (:foreground ,(funcall a 'c2)))))
         `(org-link ((t (:foreground ,(funcall u 'primary) :underline t)))))))))
(desktop-theme-apply)

;;; One Emacs: emacsclient (the work log key, the shell) opens files in it
(require 'server)
(unless (or noninteractive (server-running-p)) (server-start))
