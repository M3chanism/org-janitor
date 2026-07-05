(defun my-org-roam-find-orphaned-attachments ()
  "Find org-attach directories in the roam data dir whose IDs no longer
exist in any org file under the roam directory, and show their files in dired."
  (interactive)
  (let* ((roam-dir (expand-file-name "roam/" my-orgdir))
         (data-dir (expand-file-name "data/" roam-dir))
         (orphans '()))
    (dolist (prefix-dir (directory-files data-dir t "\\`[^.]"))
      (when (file-directory-p prefix-dir)
        (dolist (rest-dir (directory-files prefix-dir t "\\`[^.]"))
          (when (file-directory-p rest-dir)
            (let* ((id (concat (file-name-nondirectory prefix-dir)
                               (file-name-nondirectory rest-dir)))
                   (found (string-match-p
                           "[^\n]"
                           (shell-command-to-string
                            (format "grep -rlF %s --include='*.org' %s"
                                    (shell-quote-argument id)
                                    (shell-quote-argument roam-dir))))))
              (unless found
                (setq orphans
                      (append orphans
                              (directory-files-recursively rest-dir ".")))))))))
    (if orphans
        (dired (cons "Orphaned attachments" orphans))
      (message "No orphaned attachments found."))))

(provide 'org-janitor)
