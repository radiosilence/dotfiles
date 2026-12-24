; The whole of a JavaScript template, which the shell parser may have made nothing
; of
((program) @injection.content
  (#set! injection.language "template")
  (#set! injection.include-children))

((ERROR) @injection.content
  (#not-has-ancestor? @injection.content "program" "ERROR")
  (#set! injection.language "template")
  (#set! injection.include-children))
