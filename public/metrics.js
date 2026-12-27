const panel = document.querySelector('#metrics')
const updated = document.querySelector('#metrics-time')
const uptime = document.querySelector('#uptime')
const tiles = [...panel.querySelectorAll('div')]
const gib = n => (n / 1073741824).toFixed(1)
let loading = false

function tile(index, text, percent, note) {
  const box = tiles[index]
  box.querySelector('b').textContent = text ?? '—'
  box.querySelector('small').textContent = text == null ? 'Unavailable' : note
  const bar = box.querySelector('meter')
  if (bar) {
    bar.hidden = percent == null
    bar.value = percent ?? 0
  }
}

async function refreshMetrics() {
  if (document.hidden || loading) return
  loading = true
  try {
    const response = await fetch('/backups/metrics', {cache:'no-store',signal:AbortSignal.timeout(8000)})
    const data = await response.json()
    if (!response.ok || !('cpu' in data)) throw Error()
    tile(0, data.cpu == null ? null : data.cpu+'%', data.cpu, 'All cores')
    tile(1, data.temperature == null ? null : data.temperature+' °C', null, 'Processor')
    ;[data.memory, data.disk].forEach((value,i) => {
      const percent = value?.[1] ? Math.round(100*value[0]/value[1]) : null
      tile(i+2, percent == null ? null : percent+'%', percent,
        value ? gib(value[0])+' / '+gib(value[1])+' GiB' : '')
    })
    const t = data.uptime
    uptime.textContent = t == null ? '' : 'Up '+Math.floor(t/86400)+'d '+Math.floor(t/3600%24)+'h '+Math.floor(t/60%60)+'m'
    updated.textContent = 'Updated '+new Date().toLocaleTimeString()
  } catch {
    tiles.forEach((_,i) => tile(i,null))
    uptime.textContent = ''
    updated.textContent = 'Metrics unavailable · retrying in 15 seconds'
  } finally {
    loading = false
  }
}
refreshMetrics()
setInterval(refreshMetrics,15000)
document.addEventListener('visibilitychange',refreshMetrics)
