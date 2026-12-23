;;;; Lets the bars of a chart grow once the chart is in view.

(defun start-chart (entry)
  (when (@ entry is-intersecting)
    (add-class (@ entry target) "run")
    (chain watcher (unobserve (@ entry target)))))

(var watcher (make-watcher start-chart threshold 0.6))

(unless (@ (match-media "(prefers-reduced-motion: reduce)") matches)
  (do-each (chart (select-all ".bars"))
    (add-class chart "racing")
    (chain watcher (observe chart))))
