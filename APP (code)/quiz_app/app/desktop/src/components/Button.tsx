import { ButtonHTMLAttributes } from 'react';
type Props = ButtonHTMLAttributes<HTMLButtonElement> & { variant?: 'primary' | 'ghost' };
export default function Button({ variant = 'primary', className = '', ...props }: Props) { return <button {...props} className={`action-button ${variant} ${className}`} />; }
