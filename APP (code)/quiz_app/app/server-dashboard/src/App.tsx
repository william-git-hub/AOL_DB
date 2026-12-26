import { useEffect, useState } from "react";
import type { ActivityLog } from "./model/activity";
import type { EventLog } from "./model/event";
import type { Manufacturer } from "./model/manufacturer";
import type { Operator } from "./model/operator";
import type { Warehouse } from "./model/warehouse";
import {
    fetchActivityLogData,
    fetchEventLogData,
    fetchManufacturerData,
    fetchOperatorData,
    fetchWarehouseData,
} from "./services/data.service";
import LogList from "./components/LogList";
import Panel from "./components/Panel";
import TerraMap from "./components/TerraMap";
import TopBar from "./components/TopBar";

const POLL_INTERVAL = 3000;

export default function App() {
    const [operators, setOperators] = useState<Operator[]>([]);
    const [warehouses, setWarehouses] = useState<Warehouse[]>([]);
    const [manufacturers, setManufacturers] = useState<Manufacturer[]>([]);
    const [eventLogs, setEventLogs] = useState<EventLog[]>([]);
    const [activityLogs, setActivityLogs] = useState<ActivityLog[]>([]);
    const [error, setError] = useState<string | null>(null);
    const [syncedAt, setSyncedAt] = useState<Date | null>(null);

    useEffect(() => {
        function load() {
            Promise.all([
                fetchOperatorData(),
                fetchWarehouseData(),
                fetchManufacturerData(),
                fetchEventLogData(),
                fetchActivityLogData(),
            ])
                .then(([operators, warehouses, manufacturers, eventLogs, activityLogs]) => {
                    setOperators(operators);
                    setWarehouses(warehouses);
                    setManufacturers(manufacturers);
                    setEventLogs(eventLogs);
                    setActivityLogs(activityLogs);
                    setError(null);
                    setSyncedAt(new Date());
                })
                .catch((err) => setError(String(err)));
        }

        load();
        const timer = setInterval(load, POLL_INTERVAL);
        return () => clearInterval(timer);
    }, []);

    const couriers = operators.filter((o) => o.role === "Courier");

    return (
        <div className="monitor-shell">
            <TopBar
                error={error}
                syncedAt={syncedAt}
                stats={[
                    { label: "Operators", value: operators.length },
                    {
                        label: "Couriers Ready",
                        value: `${couriers.filter((c) => c.availability === 1).length}/${couriers.length}`,
                    },
                    { label: "Warehouses", value: warehouses.length },
                    { label: "Manufacturers", value: manufacturers.length },
                ]}
            />

            {error && <div className="monitor-error" role="alert">Connection lost. Showing the last received data. Check the backend on port 3100; reconnection is automatic.</div>}
            <main className="monitor-layout">
                <Panel
                    className="map-panel"
                    code="M-01"
                    title="Terra Map"
                    aside={
                        <span className="map-legend">
                            <span className="flex items-center gap-1.5">
                                <span className="size-2 bg-signal" /> COURIER
                            </span>
                            <span className="flex items-center gap-1.5">
                                <span className="size-2 bg-white" /> DISPATCHER
                            </span>
                            <span className="flex items-center gap-1.5">
                                <img src="/map/warehouse.svg" alt="" className="size-4" /> WAREHOUSE
                            </span>
                            <span className="flex items-center gap-1.5">
                                <img src="/map/manufacturer.svg" alt="" className="size-4" /> MANUFACTURER
                            </span>
                        </span>
                    }
                >
                    <TerraMap operators={operators} warehouses={warehouses} manufacturers={manufacturers} />
                </Panel>

                <div className="log-rail">
                    <Panel
                        code="L-01"
                        title="Event Log"
                        aside={<span className="meta">{eventLogs.length} EVENTS</span>}
                    >
                        <LogList
                            empty="NO EVENT YET"
                            entries={[...eventLogs].reverse().map((log) => ({
                                id: log.id,
                                time: log.created_at,
                                tag: `T${String(log.event_type_id).padStart(2, "0")}`,
                                text: log.description,
                            }))}
                        />
                    </Panel>

                    <Panel
                        code="L-02"
                        title="Activity Log"
                        aside={<span className="meta">{activityLogs.length} ENTRIES</span>}
                    >
                        <LogList
                            empty="NO ACTIVITY YET"
                            entries={[...activityLogs].reverse().map((log) => ({
                                id: log.id,
                                time: log.timestamp,
                                text: log.description,
                            }))}
                        />
                    </Panel>
                </div>
            </main>
        </div>
    );
}
