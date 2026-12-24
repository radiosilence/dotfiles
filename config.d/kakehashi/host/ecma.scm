; The whole template is one script, `${}` included: cut into the pieces between
; them, a quote or heredoc opened in one piece would not close in the next. Shell
; keeps its backticks, which read as a command substitution and tell the
; shellcheck wrapper that `${}` and escapes are the template's.

; A template that opens like a shell script, whatever it is passed to
((template_string) @injection.content
  (#match? @injection.content "^`\\s*(#!.*\\b(ba|z|da)?sh\\b|set -[a-z]*[eux])")
  (#set! injection.language "bash")
  (#set! injection.include-children))

; Pulumi command resources, whose scripts may open with an interpolation
(new_expression
  constructor: (member_expression property: (property_identifier) @_class)
  (#eq? @_class "Command")
  arguments: (arguments (object (pair
    key: (property_identifier) @_key
    (#any-of? @_key "create" "update" "delete")
    value: [
      (template_string) @injection.content
      (call_expression arguments: (template_string) @injection.content)
      (call_expression arguments: (arguments (call_expression arguments: (template_string) @injection.content)))
    ])))
  (#not-match? @injection.content "^`\\s*(#!.*\\b(ba|z|da)?sh\\b|set -[a-z]*[eux])")
  (#set! injection.language "bash")
  (#set! injection.include-children))

(new_expression
  constructor: (member_expression property: (property_identifier) @_class)
  (#eq? @_class "Command")
  arguments: (arguments (object (pair
    key: (property_identifier) @_key
    (#any-of? @_key "create" "update" "delete")
    value: (string (string_fragment) @injection.content))))
  (#set! injection.language "bash"))

; /* bash */ `...`, for templates the rules above miss
((comment) @_tag
  .
  [
    (template_string) @injection.content
    (call_expression arguments: (template_string) @injection.content)
  ]
  (#match? @_tag "^/\\*\\s*(ba)?sh\\s*\\*/$")
  (#set! injection.language "bash")
  (#set! injection.include-children))

; /* awk */ `...`, for any other language
((comment) @injection.language
  .
  [
    (template_string) @injection.content
    (call_expression arguments: (template_string) @injection.content)
  ]
  (#lua-match? @injection.language "^/%*%s*%w+%s*%*/$")
  (#not-match? @injection.language "^/\\*\\s*(ba)?sh\\s*\\*/$")
  (#gsub! @injection.language "^/%*%s*(%w+)%s*%*/$" "%1")
  (#set! injection.include-children)
  (#offset! @injection.content 0 1 0 -1))
