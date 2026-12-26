# VENGERS Logistics

Current identities: DUM is Dispatcher; Batman, Spodermon, Joker and Robin are Couriers. User-provided JPG assets are loaded by lowercase codename. Active database: `vengers`.

A local medicine-distribution simulation for database coursework. Dispatchers assign ready order items to available couriers; couriers pick up medicine and deliver to warehouses. The separate map dashboard monitors operators, facilities, events and activity logs.

React 19/TypeScript/Tailwind frontends: `desktop` runs inside Tauri, and `server-dashboard` runs in a browser. The Rust API and MariaDB database are existing operational dependencies. Frontend configuration uses port 3100.

Preserve real data, API contracts, role/operator switching, status filters, distance and availability rules, dispatch/pickup/delivery actions, polling and map geometry. Do not execute SQL or change backend behavior as part of the UI redesign.

Approved by user: Ide 1, separate Dispatcher and Terra Map desktop screens, Obsidian–Amber palette, Barlow plus JetBrains Mono. Keep the design simple; no glow, gradients, decorative analytics or invented features. Courier view inherits the same visual system while retaining its existing controls.
