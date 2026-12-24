; The script between a template's `${}`, parsed as one so that a quote or a heredoc
; can span them
(program . (expression_statement (template_string
  [(string_fragment) (escape_sequence)] @injection.content
  (#set! injection.language "shell_template_text")
  (#set! injection.combined))))
