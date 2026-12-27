// Disable the MathJax context menu, because some of its options need files that are not on our web site. Selecting one
// of these options would hide all formulas, and MathJax remembers the selection for later visits. For the same reason,
// remove any selection that a visitor made before the menu was disabled.
window.MathJax.options.enableMenu = false;
try { localStorage.removeItem("MathJax-Menu-Settings"); } catch (error) {}
