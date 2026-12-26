import { Operator, Role } from '../model/operator';
import OperatorIcon from './OperatorIcon';
type Props = { role: Role; onRoleChange: (role: Role) => void; operator: Operator | null; options: Operator[]; onSelect: (id: number) => void };
function coord(n: number) { return n.toFixed(2).padStart(7, '0'); }
export default function Header({ role, onRoleChange, operator, options, onSelect }: Props) {
    return <header className="terminal-header">
        <div className="brand"><span className="brand-mark" aria-hidden="true" /><div><p className="brand-name">VENGERS</p><p className="brand-caption">LOGISTICS</p></div></div>
        <nav className="role-nav" aria-label="Terminal role">{(['Dispatcher', 'Courier'] as const).map((name) => <button key={name} aria-current={role === name ? 'page' : undefined} onClick={() => onRoleChange(name)}>{name}</button>)}</nav>
        <div className="operator-picker">
            {operator && <OperatorIcon key={operator.id} operator={operator} size="size-12" />}
            <div><select className="operator-select" aria-label={`Switch ${role.toLowerCase()}`} disabled={!operator} value={operator?.id ?? ''} onChange={(e) => onSelect(Number(e.target.value))}>
                {!operator && <option value="">Connecting…</option>}{options.map((option) => <option key={option.id} value={option.id}>{option.codename}</option>)}
            </select><p className="operator-caption">{role} Terminal</p></div>
        </div>
        <div className="location-readout"><p className="meta">LOCATION</p><p><span className="text-steel">X</span> {operator ? coord(operator.x_position) : '—'} <span className="text-steel">/ Y</span> {operator ? coord(operator.y_position) : '—'}</p></div>
    </header>;
}
