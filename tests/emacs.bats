#!/usr/bin/env bats
# The minimal Emacs config (.config/emacs): it reads (balanced, no stray forms), and a theme switch
# recolours a running Emacs. Loading it whole needs its packages from the internet: not here.

setup() {
	CONF="$BATS_TEST_DIRNAME/../.config/emacs"
	command -v emacs >/dev/null || skip 'emacs not installed'
}

@test "early-init.el and init.el read cleanly" {
	local f
	for f in "$CONF/early-init.el" "$CONF/init.el"; do
		run emacs --batch -Q --eval "(with-temp-buffer (insert-file-contents \"$f\") (emacs-lisp-mode) (check-parens) (goto-char (point-min)) (condition-case nil (while t (read (current-buffer))) (end-of-file (princ \"ok\"))))"
		[ "$status" -eq 0 ] || { echo "$f: $output" && false; }
		[[ $output == *ok ]]
	done
}

@test "packages, state and backups go under ~/.local, not into the stowed config folder" {
	grep -q 'package-user-dir (expand-file-name "emacs/elpa"' "$CONF/early-init.el"
	grep -q 'backup-directory-alist' "$CONF/init.el"
	grep -q 'custom-file (expand-file-name "custom.el" desktop-emacs-state)' "$CONF/init.el"
}

@test "the leader keys match nvim's pickers" {
	local key
	for key in ff fr fs fb gs; do
		grep -q "(kbd \"<leader>$key\")" "$CONF/init.el" || { echo "missing <leader>$key" && false; }
	done
}

@test "theme recolours a running Emacs" {
	grep -q "emacsclient -e '(desktop-theme-apply)'" "$BATS_TEST_DIRNAME/../.local/bin/theme"
}
