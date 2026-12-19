import { execFileSync } from 'node:child_process'
function sql(statement) {
  return execFileSync('psql', ['-XAt', '-v', 'ON_ERROR_STOP=1', '-c', statement], { encoding: 'utf8' }).trim()
}
export function generateStaticParams() {
  return sql('SELECT DISTINCT category FROM products ORDER BY category').split('\n').map(id => ({ id }))
}
export default async function Category({ params }) {
  const { id } = await params
  if (!/^[1-9]\d?$/.test(id)) throw Error('unexpected category')
  const rows = sql('SELECT title FROM products WHERE category=' + Number(id) + ' ORDER BY id').split('\n')
  return <main><h1>Category {id}</h1><ul>{rows.map(title => <li key={title}>{title}</li>)}</ul></main>
}
