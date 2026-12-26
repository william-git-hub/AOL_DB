import { useEffect, useState } from "react";
import { invoke } from "@tauri-apps/api/core";
import { listen } from "@tauri-apps/api/event";
import { Operator, Role } from "./model/operator";
import { OrderItem } from "./model/order-item";
import Header from "./components/Header";
import CourierPage from "./pages/CourierPage";
import DispatcherPage from "./pages/DispatcherPage";

export default function App() {
    const [operators, setOperators] = useState<Operator[]>([]);
    const [items, setItems] = useState<OrderItem[]>([]);
    const [error, setError] = useState<string | null>(null);
    const [role, setRole] = useState<Role>("Dispatcher");
    const [selected, setSelected] = useState<Record<Role, number | null>>({ Dispatcher: null, Courier: null });

    useEffect(() => {
        const listeners = Promise.all([
            listen<Operator[]>("operator-list", (e) => {
                setOperators(e.payload);
                setError(null);
            }),
            listen<OrderItem[]>("order-item-list", (e) => setItems(e.payload)),
            listen<string>("server-error", (e) => setError(e.payload)),
        ]);
        listeners.then(() => invoke("refresh_data"));
        return () => {
            listeners.then((unlisten) => unlisten.forEach((fn) => fn()));
        };
    }, []);

    const options = operators.filter((o) => o.role === role);
    const current = options.find((o) => o.id === selected[role]) ?? options[0] ?? null;
    const couriers = operators.filter((o) => o.role === "Courier");

    return (
        <div className="terminal-shell">
                <Header
                    role={role}
                    onRoleChange={setRole}
                    operator={current}
                    options={options}
                    onSelect={(id) => setSelected({ ...selected, [role]: id })}
                />

                <main className="terminal-content">
                    {error ? (
                        <div className="notice" role="alert"><h2>Server connection unavailable</h2><p>{error}</p><p className="mt-2 text-steel">Check the backend on port 3100. The terminal reconnects automatically.</p></div>
                    ) : role === "Dispatcher" ? (
                        <DispatcherPage couriers={couriers} items={items} />
                    ) : (
                        current ? <CourierPage key={current.id} courier={current} items={items} /> : <div className="empty-state" role="status">Connecting to the logistics server…</div>
                    )}
                </main>
        </div>
    );
}
