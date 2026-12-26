import { useState } from 'react';
import { invoke } from '@tauri-apps/api/core';
import { Operator } from '../model/operator';
import { ORDER_STATUSES, OrderItem, OrderStatus, distance, statusLabel } from '../model/order-item';
import Button from '../components/Button';
import OperatorIcon from '../components/OperatorIcon';
import Panel from '../components/Panel';
import StatusMark from '../components/StatusMark';
type Props = { couriers: Operator[]; items: OrderItem[] };

export default function DispatcherPage({ couriers, items }: Props) {
    const [status, setStatus] = useState<OrderStatus>('READY_FOR_PICKUP');
    const [itemId, setItemId] = useState<number | null>(null);
    const [courierId, setCourierId] = useState<number | null>(null);
    const [message, setMessage] = useState<string | null>(null);
    const [busy, setBusy] = useState(false);
    const shown = items.filter((item) => item.status === status);
    const item = items.find((i) => i.id === itemId && i.status === 'READY_FOR_PICKUP') ?? null;
    const courier = couriers.find((c) => c.id === courierId && c.availability === 1) ?? null;
    function range(c: Operator) { return item ? distance(c.x_position, c.y_position, item.pickup.x_position, item.pickup.y_position) : 0; }
    async function assign() {
        if (!item || !courier || busy) return;
        setBusy(true); setMessage(null);
        try {
            await invoke('dispatch_operator', { operator_id: courier.id, order_item_id: item.id });
            setMessage(`${courier.codename} assigned to order item #${item.id}`);
            setItemId(null); setCourierId(null);
        } catch (err) { setMessage(String(err)); } finally { setBusy(false); }
    }
    return <div className="dispatcher-layout">
        <Panel code="D-01" title="Order items" aside={<span className="meta">{items.length} TOTAL</span>}
            toolbar={<div className="status-filters" role="group" aria-label="Filter order status">{ORDER_STATUSES.map((s) => <button key={s} className="status-filter" aria-pressed={s === status} onClick={() => setStatus(s)}><strong>{items.filter((i) => i.status === s).length}</strong><span>{statusLabel(s)}</span></button>)}</div>}>
            <table className="order-table"><caption className="sr-only">Order items: {statusLabel(status)}</caption>
                <colgroup><col style={{width:'8%'}}/><col style={{width:'25%'}}/><col style={{width:'9%'}}/><col style={{width:'24%'}}/><col style={{width:'24%'}}/><col style={{width:'10%'}}/></colgroup>
                <thead><tr><th scope="col">ID</th><th scope="col">Medicine</th><th scope="col" className="quantity">Qty</th><th scope="col">Pickup</th><th scope="col">Destination</th><th scope="col">Courier</th></tr></thead>
                <tbody>{shown.map((i) => {
                    const selectable = i.status === 'READY_FOR_PICKUP'; const selected = i.id === item?.id;
                    return <tr key={i.id} className={`${selectable ? 'selectable' : ''} ${selected ? 'selected' : ''}`} onClick={() => selectable && !busy && setItemId(selected ? null : i.id)}>
                        <td>{selectable ? <button className="item-toggle" disabled={busy} aria-label={`Select order item ${i.id}: ${i.medicine_name}`} aria-pressed={selected} onClick={(e) => { e.stopPropagation(); setItemId(selected ? null : i.id); }}>#{i.id}</button> : <span className="font-mono text-xs text-steel">#{i.id}</span>}</td>
                        <td className="font-semibold">{i.medicine_name}</td><td className="quantity">{i.quantity}</td><td className="cell-meta">{i.pickup.name}</td><td className="cell-meta">{i.destination.name}</td><td className="cell-meta">{i.courier_codename ?? '—'}</td>
                    </tr>;
                })}</tbody>
            </table>
            {shown.length === 0 && <div className="empty-state"><p>No order items in this status</p><p className="text-sm">Choose another status to view its items.</p></div>}
        </Panel>
        <Panel code="D-02" title="Couriers" aside={<span className="meta">{couriers.filter((c) => c.availability === 1).length}/{couriers.length} READY</span>}
            footer={<>
                <dl className="assignment-summary"><dt>Order item</dt><dd>{item ? `#${item.id}` : 'Select a ready item'}</dd>
                    {item && <><dt>Medicine</dt><dd>{item.medicine_name}</dd><dt>Quantity</dt><dd className="font-mono">{item.quantity} PCS</dd><dt>Pickup</dt><dd>{item.pickup.name}</dd><dt>Destination</dt><dd>{item.destination.name}</dd></>}
                    <dt>Courier</dt><dd>{courier?.codename ?? 'Select an available courier'}</dd></dl>
                <Button className="w-full" disabled={!item || !courier || busy} aria-busy={busy} onClick={assign}>{busy ? 'Assigning…' : 'Assign courier'}</Button>
                {message && <p className="inline-message mt-3" role="status">{message}</p>}
            </>}>
            <ul>{couriers.map((c) => {
                const available = c.availability === 1; const selected = c.id === courier?.id;
                return <li key={c.id}><button className="courier-option" disabled={!available || busy} aria-pressed={selected} onClick={() => setCourierId(selected ? null : c.id)}>
                    <OperatorIcon operator={c} size="size-12"/><span className="min-w-0"><span className="courier-name">{c.codename}</span><StatusMark status={available ? 'AVAILABLE' : 'ON_DUTY'}/></span>
                    <span className="courier-specialty">{item && available ? <span className="font-mono text-signal">{range(c).toFixed(0)} u</span> : c.region_specialty}<small>{item && available ? 'Distance to pickup' : 'Specialty'}</small></span>
                </button></li>;
            })}</ul>
            {couriers.length === 0 && <div className="empty-state">No couriers available in the current data</div>}
        </Panel>
    </div>;
}
