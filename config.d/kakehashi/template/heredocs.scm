; As in queries/bash/injections.scm, but for heredocs that hold none of the
; template's `${}`: kakehashi misplaces the colours of a region within a region
; that has gaps.
(redirected_statement
  redirect: (file_redirect destination: (word) @injection.language)
  redirect: (heredoc_redirect (heredoc_body) @injection.content)
  (#lua-match? @injection.language "%.%w+$")
  (#not-match? @injection.content "(^|[^\\\\])\\$\\{")
  (#gsub! @injection.language "^.*%.(%w+)$" "%1"))

(redirected_statement
  redirect: (file_redirect destination: (word) @_file)
  redirect: (heredoc_redirect (heredoc_body) @injection.content)
  (#not-lua-match? @_file "%.%w+$")
  (#match? @injection.content "^\\s*#!.*\\b(ba|z|da)?sh\\b")
  (#not-match? @injection.content "(^|[^\\\\])\\$\\{")
  (#set! injection.language "bash"))
