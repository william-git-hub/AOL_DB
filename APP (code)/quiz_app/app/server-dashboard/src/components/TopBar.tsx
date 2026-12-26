type Props = { stats: { label: string; value: string | number }[]; error: string | null; syncedAt: Date | null };
export default function TopBar({ stats, error, syncedAt }: Props) {
    return <header className="monitor-header">
        <div className="brand"><span className="brand-mark" aria-hidden="true"/><div><p className="brand-name">VENGERS</p><p className="brand-caption">CONTROL</p></div></div>
        <dl className="monitor-stats">{stats.map((stat) => <div key={stat.label}><dt>{stat.label}</dt><dd>{stat.value}</dd></div>)}</dl>
        <div className="connection-status" role="status"><div><p className="meta">SERVER LINK</p><p>{error ? 'OFFLINE' : syncedAt ? `LIVE ${syncedAt.toLocaleTimeString([], { hour12: false })}` : 'CONNECTING'}</p></div><span className={`brand-mark ${error ? 'offline' : ''}`} aria-hidden="true"/></div>
    </header>;
}
