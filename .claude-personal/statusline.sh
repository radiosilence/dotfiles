#!/usr/bin/env bash
# Claude Code's status line: model and effort, context size, plan limits, and
# how long the prompt cache has left. A cold cache shows what the next message
# has to send again at full price.
exec jq -r '
  def paint($c): "\u001b[\($c)m\(.)\u001b[0m";
  def level($warn; $bad): if . >= $bad then 31 elif . >= $warn then 33 else 2 end;
  def k: if . >= 1000 then "\(. / 1000 | round)k" else "\(.)" end;
  def limit($name): if .used_percentage == null then empty else
    (.used_percentage | round) as $p
    | "\($name) \($p)%\(if $p >= 70 and .resets_at then " until \(.resets_at | strflocaltime(if . - now > 86400 then "%a %H:%M" else "%H:%M" end))" else "" end)"
    | paint($p | level(70; 90)) end;
  [
    (.model.display_name // empty | paint(36)),
    (.effort.level // empty | paint(if . == "xhigh" or . == "max" then 33 else 2 end)),
    (.context_window | select(.used_percentage != null)
      | (.total_input_tokens // 0) as $t
      | "ctx \($t | k) \(.used_percentage | round)%" | paint($t | level(150000; 300000))),
    (.rate_limits.five_hour // {} | limit("5h")),
    (.rate_limits.seven_day // {} | limit("7d")),
    (.prompt_cache // {} | select(.caching_observed)
      | if .warm and .expires_at and .expires_at > now
        then "cache \((.expires_at - now) / 60 | ceil)m" | paint(2)
        else "cache cold\(if .recache_tokens_if_cold then " (\(.recache_tokens_if_cold | k))" else "" end)" | paint(31) end)
  ] | join("  ")'
