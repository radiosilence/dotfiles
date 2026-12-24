; Shell under the keys GitHub Actions, GitLab CI, Taskfile and Pulumi's command
; provider use for it
(block_mapping_pair
  key: (flow_node) @_key
  (#any-of? @_key "run" "before_script" "after_script" "cmd" "cmds" "sh" "create" "update" "delete")
  value: (block_node (block_scalar) @injection.content)
  (#set! injection.language "bash")
  (#offset! @injection.content 0 1 0 0))

(block_mapping_pair
  key: (flow_node) @_key
  (#any-of? @_key "run" "script" "before_script" "after_script" "cmd" "cmds" "sh")
  value: (flow_node (plain_scalar (string_scalar) @injection.content))
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_key
  (#any-of? @_key "script" "before_script" "after_script" "cmds")
  value: (block_node (block_sequence (block_sequence_item
    (flow_node (plain_scalar (string_scalar) @injection.content)))))
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_key
  (#any-of? @_key "script" "before_script" "after_script" "cmds")
  value: (block_node (block_sequence (block_sequence_item
    (block_node (block_scalar) @injection.content))))
  (#set! injection.language "bash")
  (#offset! @injection.content 0 1 0 0))

; `script` is JavaScript in actions/github-script's `with`, and shell elsewhere
(block_mapping_pair
  key: (flow_node) @_parent
  (#not-eq? @_parent "with")
  value: (block_node (block_mapping (block_mapping_pair
    key: (flow_node) @_key
    (#eq? @_key "script")
    value: (block_node (block_scalar) @injection.content))))
  (#set! injection.language "bash")
  (#offset! @injection.content 0 1 0 0))

; A file held in a ConfigMap or similar: `nginx.yaml: |`
(block_mapping_pair
  key: (flow_node) @injection.language
  value: (block_node (block_scalar) @injection.content)
  (#lua-match? @injection.language "%.%w+$")
  (#gsub! @injection.language "^.*%.(%w+)$" "%1")
  (#offset! @injection.content 0 1 0 0))

; A list item that opens like a shell script, such as a container's `args`
(block_sequence_item
  (block_node (block_scalar) @injection.content)
  (#match? @injection.content "^[|>][^\\n]*\\n\\s*(#!.*\\b(ba|z|da)?sh\\b|set -[a-z]*[eux])")
  (#set! injection.language "bash")
  (#offset! @injection.content 0 1 0 0))
