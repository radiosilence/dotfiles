;; extends

; cat > config.yaml <<EOF
(redirected_statement
  redirect: (file_redirect destination: (word) @injection.language)
  redirect: (heredoc_redirect (heredoc_body) @injection.content)
  (#lua-match? @injection.language "%.%w+$")
  (#gsub! @injection.language "^.*%.(%w+)$" "%1"))

; cat > /usr/local/bin/foo <<EOF
; #!/bin/sh
(redirected_statement
  redirect: (file_redirect destination: (word) @_file)
  redirect: (heredoc_redirect (heredoc_body) @injection.content)
  (#not-lua-match? @_file "%.%w+$")
  (#match? @injection.content "^\\s*#!.*\\b(ba|z|da)?sh\\b")
  (#set! injection.language "bash"))
