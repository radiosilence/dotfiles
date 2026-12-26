---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs}"
---

# React and TypeScript

- mise, oxc, aube.
- No `useEffect` anti-patterns.
- Lean on inference: no explicit return types or redundant types. No type assertions (`as`, `!`, any-returning helpers); narrow with guards.
- Non-GraphQL external data is parsed with zod, types inferred.
- Minimise state: derive, use browser state (forms, nuqs). Zustand over prop-drilling.
