; mise tasks
(pair (bare_key) @_key
  [(string) @injection.content (array (string) @injection.content)]
  (#eq? @_key "run")
  (#not-lua-match? @injection.content "^'''")
  (#not-lua-match? @injection.content "^\"\"\"")
  (#set! injection.language "bash")
  (#offset! @injection.content 0 1 0 -1))

(pair (bare_key) @_key
  [(string) @injection.content (array (string) @injection.content)]
  (#eq? @_key "run")
  (#match? @injection.content "^('''|\"\"\")")
  (#set! injection.language "bash")
  (#offset! @injection.content 0 3 0 -3))
