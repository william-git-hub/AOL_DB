import type { ReactNode } from 'react';
type Props = { code: string; title: string; aside?: ReactNode; footer?: ReactNode; className?: string; children: ReactNode; toolbar?: ReactNode };
export default function Panel({ code, title, aside, footer, className = '', children, toolbar }: Props) {
    return <section className={`app-panel ${className}`} aria-label={title}>
        <header className="panel-header"><span className="panel-tick" aria-hidden="true" /><span className="panel-code">{code}</span><h2>{title}</h2><div className="panel-aside">{aside}</div></header>
        {toolbar}<div className="panel-body">{children}</div>{footer && <footer className="panel-footer">{footer}</footer>}
    </section>;
}
