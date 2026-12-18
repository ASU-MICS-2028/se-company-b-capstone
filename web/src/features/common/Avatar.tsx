/** "KA" from "Kojo Auto Works". */
function initials(name: string): string {
  return name
    .split(/\s+/)
    .filter((w) => /^[A-Za-zÀ-ÿ]/.test(w))
    .slice(0, 2)
    .map((w) => w[0].toUpperCase())
    .join('')
}

/** The same colour for the same person or listing every time. */
function avatarTone(key: string): string {
  const tones = ['teal', 'amber', 'green', 'rust']
  const n = [...key].reduce((sum, c) => sum + c.charCodeAt(0), 0)
  return tones[n % tones.length]
}

/** A coloured initials badge. Decorative: the name is always written next to it. */
export function Avatar({ name, id }: { name: string; id: string | number }) {
  return (
    <span className={`avatar tone-${avatarTone(String(id))}`} aria-hidden="true">
      {initials(name)}
    </span>
  )
}
