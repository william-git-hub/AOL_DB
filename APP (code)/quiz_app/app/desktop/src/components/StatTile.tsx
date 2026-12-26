type Props = { label: string; value: string | number; unit?: string };
export default function StatTile({ label, value, unit }: Props) { return <div className="job-stat"><p>{label}</p><p>{value}{unit && <span className="ml-2 font-mono text-xs text-steel">{unit}</span>}</p></div>; }
