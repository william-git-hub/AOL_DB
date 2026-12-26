import type { ReactNode } from "react";

type Props = { x: number; y: number; title: string; detail: string; children: ReactNode };

export default function Marker({ x, y, title, detail, children }: Props) {
    return (
        <div
            className="group pointer-events-auto absolute -translate-x-1/2 -translate-y-1/2 hover:z-30 focus-visible:z-30"
            tabIndex={0}
            role="img"
            aria-label={`${title}. ${detail}. X ${x.toFixed(2)}, Y ${y.toFixed(2)}`}
            style={{ left: `${x / 10}%`, top: `${(800 - y) / 8}%` }}
        >
            {children}
            <div className="marker-tooltip pointer-events-none absolute bottom-full mb-2 hidden border border-ash/60 bg-slate px-3 py-2 text-white group-hover:block group-focus-visible:block"
                style={{ left: x < 330 ? 0 : x > 670 ? undefined : '50%', right: x > 670 ? 0 : undefined, transform: x < 330 || x > 670 ? undefined : 'translateX(-50%)' }}>
                <p className="text-xs font-semibold tracking-wider uppercase">{title}</p>
                <p className="font-mono text-xs text-steel uppercase">{detail}</p>
                <p className="font-mono text-xs text-steel">
                    X {x.toFixed(2)} / Y {y.toFixed(2)}
                </p>
            </div>
        </div>
    );
}
