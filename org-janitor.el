;;; org-janitor.el --- Find orphaned org-attach directories  -*- lexical-binding: t; -*-

;; Author: Justin
;; Version: 0.1.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: org, files, maintenance
;; URL: https://example.com/org-janitor

;;; Commentary:

;; org-janitor helps you keep your org-roam attachment data tidy.  It
;; scans the org-attach data directory for attachment directories whose
;; IDs are no longer referenced by any org file in your roam directory,
;; and shows the orphaned files in a Dired buffer so you can inspect
;; and delete them.
;;
;; Configuration with use-package:
;;
;;   (use-package org-janitor
;;     :custom
;;     (org-janitor-roam-dir "~/org/roam/")
;;     (org-janitor-data-dir "~/org/roam/data/"))
;;
;; If `org-janitor-data-dir' is nil, it defaults to the "data/"
;; subdirectory of `org-janitor-roam-dir'.

;;; Code:

(require 'dired)

(defgroup org-janitor nil
  "Find and clean up orphaned org-attach directories."
  :group 'org
  :prefix "org-janitor-")

(defcustom org-janitor-roam-dir
  (expand-file-name "roam/" (or (bound-and-true-p org-directory) "~/org/"))
  "Directory containing the org files to search for attachment IDs."
  :type 'directory
  :group 'org-janitor)

(defcustom org-janitor-data-dir nil
  "Directory containing org-attach data directories.
If nil, defaults to the \"data/\" subdirectory of `org-janitor-roam-dir'."
  :type '(choice (const :tag "Default (roam-dir/data/)" nil)
                 (directory :tag "Custom directory"))
  :group 'org-janitor)

(defcustom org-janitor-grep-program "grep"
  "Program used to search org files for attachment IDs."
  :type 'string
  :group 'org-janitor)

(defun org-janitor--data-dir ()
  "Return the effective data directory."
  (or org-janitor-data-dir
      (expand-file-name "data/" org-janitor-roam-dir)))

(defun org-janitor--id-referenced-p (id)
  "Return non-nil if ID occurs in any org file under `org-janitor-roam-dir'."
  (string-match-p
   "[^\n]"
   (shell-command-to-string
    (format "%s -rlF %s --include='*.org' %s"
            org-janitor-grep-program
            (shell-quote-argument id)
            (shell-quote-argument (expand-file-name org-janitor-roam-dir))))))

(defun org-janitor--orphaned-files ()
  "Return a list of files belonging to orphaned attachment directories."
  (let ((data-dir (org-janitor--data-dir))
        (orphans '()))
    (unless (file-directory-p data-dir)
      (user-error "org-janitor: data directory %s does not exist" data-dir))
    (dolist (prefix-dir (directory-files data-dir t "\\`[^.]"))
      (when (file-directory-p prefix-dir)
        (dolist (rest-dir (directory-files prefix-dir t "\\`[^.]"))
          (when (file-directory-p rest-dir)
            (let ((id (concat (file-name-nondirectory prefix-dir)
                              (file-name-nondirectory rest-dir))))
              (unless (org-janitor--id-referenced-p id)
                (setq orphans
                      (nconc orphans
                             (directory-files-recursively rest-dir ".")))))))))
    orphans))

;;;###autoload
(defun org-janitor-find-orphaned-attachments ()
  "Find orphaned org-attach directories and show their files in Dired.
An attachment directory is orphaned when its ID no longer occurs in
any org file under `org-janitor-roam-dir'."
  (interactive)
  (let ((orphans (org-janitor--orphaned-files)))
    (if orphans
        (dired (cons "Orphaned attachments" orphans))
      (message "No orphaned attachments found."))))

(provide 'org-janitor)

;;; org-janitor.el ends here
