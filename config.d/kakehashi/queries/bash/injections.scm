;; extends

; cat > config.yaml <<EOF
(redirected_statement
  redirect: (file_redirect destination: (word) @injection.language)
  redirect: (heredoc_redirect (heredoc_body) @injection.content)
  (#lua-match? @injection.language "%.%w+$")
  (#gsub! @injection.language "^.*%.(%w+)$" "%1"))
