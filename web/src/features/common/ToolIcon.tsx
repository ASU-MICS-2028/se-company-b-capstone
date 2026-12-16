/** Small car-workshop icons for buttons. Decorative: the button's words carry the meaning. */
const PATHS = {
  wrench: 'M14.7 6.3a4 4 0 0 0-5.4 5.4L3 18v3h3l6.3-6.3a4 4 0 0 0 5.4-5.4l-2.6 2.6-2.4-.6-.6-2.4z',
  spanner: 'M21 4l-3 3m0 0a3 3 0 1 1-4.2 4.2L6 19a2 2 0 1 1-2.8-2.8l7.8-7.8A3 3 0 1 1 18 7z',
  gear: 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1',
  gauge: 'M4 15a8 8 0 0 1 16 0M12 15l4-4',
  clipboard: 'M9 4h6v3H9zM7 5H5v16h14V5h-2M8 12h8M8 16h5',
  key: 'M14 7a4 4 0 1 1-2.8 6.8L4 21H2v-3l1.5-1.5H6v-2.5h2.5l1.7-1.7A4 4 0 0 1 14 7zM16 9h.01',
  copy: 'M8 8h12v12H8zM4 16V4h12',
  search: 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM21 21l-4.3-4.3',
  check: 'M5 12.5l4.5 4.5L19 7',
  plus: 'M12 5v14M5 12h14',
  left: 'M15 6l-6 6 6 6',
  right: 'M9 6l6 6-6 6',
  shield: 'M12 3l7 3v5c0 4.5-3 8.5-7 10-4-1.5-7-5.5-7-10V6l7-3z',
}

export type ToolName = keyof typeof PATHS

export function ToolIcon({ name }: { name: ToolName }) {
  return (
    <svg className={`btn-icon icon-${name}`} viewBox="0 0 24 24" aria-hidden="true">
      <path d={PATHS[name]} />
    </svg>
  )
}
