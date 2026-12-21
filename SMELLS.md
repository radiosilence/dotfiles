# UI smells

Every visual choice must orient the user, communicate state or reduce friction. If it only shows that the maker knew how to make it, delete it.

- **Eyebrows.** No tiny uppercase monospace labels above headings (`01 // OVERVIEW`, `// SYSTEM STATUS`). The heading is enough.
- **Context leakage.** Copy is about the user's task, never the stack, the architecture, the brief or the prompt: no "Built with Hugo", "Processed locally in your browser", "Real services, no mocks", "Your upload is in the queue" (server state), or labels made from database fields.
- **Fake telemetry.** Badges only for exceptional, changing states (`DISCONNECTED`, `SYNCING 3`). No `ACTIVE`, `LIVE`, `VERIFIED` on normal state; nothing pulses unless a process is in flight.
- **Purple/aurora.** No indigo/violet defaults, diagonal gradients or blurred blobs. High-contrast neutrals plus one deliberate accent; flat colour over gradient.
- **Cards.** No card-in-card, notched "fingernail" tabs, or grids of identical bordered rounded boxes. Separate with spacing, rules and type scale; make the primary workspace large.
- **Emoji.** None in headings or controls. Icons from one consistent set, only where they add clarity.
- **Marketing copy.** No Elevate/Supercharge/Unleash/Empower/Seamless, no slogans, no "not just X — it's Y". No hint that repeats its button, no disabled button labelled with an instruction. Literal labels: "Projects", "Assign bugs and track progress".
- **Tasteful-AI overcorrection.** Not oatmeal backgrounds, editorial serif plus JetBrains Mono, terracotta and `//` headings either. Match the design to the domain.

Credit: https://gist.github.com/birep/bb865b2799d3f86d55fde62d7911afbb
