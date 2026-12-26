# Obsidian–Amber interface

Approved comps: `outputs/ui-konsep/IDE_1_DISPATCHER_AMBER.png` and `IDE_1_TERRA_MAP_AMBER.png` at workspace root. These define the layout hierarchy; live counts and operational data replace the illustrative snapshot values.

- Canvas #101112; panel #1c1e20; raised surface #25282b; quiet border #42474b.
- Accent #d0a264; foreground #edf0f2; secondary #bac0c5. Accent buttons use #101112 text.
- Self-host Barlow regular400/semibold600 for UI, names and prose. JetBrains Mono400/600 is reserved for IDs, quantities, timestamps and coordinates. Preserve the user's chosen families over font-ranking suggestions.
- Four-pixel spacing rhythm, 12–16px panel gaps, compact 76–88px shell header, hairline dividers. Flat panels with restrained corners. No striped backdrop or decorative clipping.
- Dispatcher: horizontal role navigation in header, main order table left, courier list and full assignment summary on right. Separate scrolling for table and courier list, with assignment action visible.
- Map: compact counters/header, larger original Terra geometry left, event/activity logs stacked right. Remove redundant HUD framing; preserve interactive map layers and marker coordinates.
- Courier: same header and palette, existing statistics, active assignment/pickup/delivery and history retained.
- Selected rows use a quiet surface step and amber indicator; disabled controls remain readable. Visible keyboard focus and operational error/loading/empty states.

Desktop target widths 1200–1920; narrower browser views stack panels in reading order. The native window keeps its existing minimum size. Data tables may scroll within their panel; shell controls remain reachable. Respect reduced-motion settings.
