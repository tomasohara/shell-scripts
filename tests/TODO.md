## Testing TODO notes

An optional priority is indicated by [Pn]
- [P3] Review https://pypi.org/project/docshtest for features
  not supported by BatsPP.
- [P2] Archive adhoc testing scripts (e.g., NOBATSPPsudo_test_simplebatspp.ipynb).
- [P1] Add tests for recent serious regressions (e.g., tar-this-dir).
- [P3] Use subshell trick when adding supporting commands in background to avoid process id display (e.g., 'sleep 10 &' => '(sleep 10 &)).
- [P2] Make sure tests generated and tested with DEBUG_LEVEL 3 or lower
  (e.g., add explicit EVAL_DEBUG_LEVEL)
- [P3] Filter rename-with-file-date output (to avoid extraneous output in notebook): about 6 of 47 cases without.

