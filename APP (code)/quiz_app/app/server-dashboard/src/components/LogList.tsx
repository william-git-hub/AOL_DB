type Entry = { id: number; time: string; tag?: string; text: string };
export default function LogList({ entries, empty }: { entries: Entry[]; empty: string }) {
    if (entries.length === 0) return <div className="empty-state">{empty}</div>;
    return <ul className="log-list">{entries.map((entry) => <li key={entry.id}>
        <time dateTime={entry.time}>{new Date(entry.time).toLocaleTimeString([], { hour12: false })}</time>
        <p>{entry.tag && <span className="log-tag">{entry.tag}</span>}{entry.text}</p>
    </li>)}</ul>;
}
