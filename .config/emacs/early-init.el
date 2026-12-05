;;; early-init.el --- before packages and the first frame  -*- lexical-binding: t; -*-
;; A minimal Emacs beside nvim: see init.el. Here only what must happen before the first frame:
;; a quiet window, packages out of the config folder, and a fast start.

;; Collect garbage rarely while starting; init.el sets a sane value once it's up
(setq gc-cons-threshold most-positive-fixnum)

;; Packages and everything Emacs writes go under ~/.local, never into this (stowed) folder
(setq package-user-dir (expand-file-name "emacs/elpa" (or (getenv "XDG_DATA_HOME") "~/.local/share")))
;; Packages compiled to native code in the background: their authors' warnings go to the log, not
;; a window popping up (they're harmless)
(setq native-comp-async-report-warnings-errors 'silent)
(when (boundp 'native-comp-eln-load-path)
  (startup-redirect-eln-cache (expand-file-name "emacs/eln-cache" (or (getenv "XDG_CACHE_HOME") "~/.cache"))))

;; No bars or splash; the frame drawn once, at its size
(setq default-frame-alist '((menu-bar-lines . 0) (tool-bar-lines . 0) (vertical-scroll-bars)
                            (internal-border-width . 16))
      inhibit-startup-screen t
      initial-scratch-message nil
      frame-inhibit-implied-resize t
      use-dialog-box nil)
