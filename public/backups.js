const section = document.querySelector('#backups')
const when = name => new Date(name.slice(0, 16).replace(
  /^(\d{4})(\d\d)(\d\d)T(\d\d)(\d\d)(\d\d)Z$/, '$1-$2-$3T$4:$5:$6Z'
))
const format = name => when(name).toLocaleString(undefined, {dateStyle:'medium',timeStyle:'short'})
const cards = new Map()

function cardFor(app) {
  if (cards.has(app)) return cards.get(app)
  const card = document.createElement('article')
  card.innerHTML = `<div><b></b><span role="status"></span>
    <details><summary></summary><ul></ul></details></div><button>Back up now</button>`
  card.querySelector('b').textContent = app
  const button = card.querySelector('button')
  button.onclick = async () => {
    button.disabled = true
    try {
      const response = await fetch('/backups/',{method:'POST',headers:{'X-Backup-App':app}})
      if (response.status !== 202) throw Error(response.status === 429 ? 'Wait one minute' : 'Request failed')
      button.textContent = 'Requested'
      setTimeout(refresh, 2000)
      setTimeout(refresh, 8000)
    } catch (error) {
      button.textContent = error.message
    }
    setTimeout(() => {button.disabled=false; button.textContent='Back up now'}, 60000)
  }
  section.append(card)
  cards.set(app,card)
  return card
}

async function refresh() {
  try {
    const response = await fetch('/backups/',{cache:'no-store'})
    if (!response.ok) throw Error()
    const apps = await response.json()
    if (!cards.size) section.replaceChildren()
    for (const [app,{state,points}] of Object.entries(apps)) {
      const card = cardFor(app)
      const label = card.querySelector('span')
      const stale = points.length && Date.now()-when(points[0]) > 36*3600000
      label.textContent = ({verified:stale?'Overdue':'Verified',pending:'Pending',running:'Running',failed:'Backup failed'})[state]
        + (points.length ? ' · '+format(points[0]) : '')
      label.style.color = stale || state==='failed' ? '#ffbc99' : '#8ce5ce'
      card.querySelector('summary').textContent = points.length+' restore points'
      card.querySelector('ul').replaceChildren(...points.map(name => {
        const li = document.createElement('li')
        li.textContent = format(name)
        return li
      }))
    }
  } catch {
    cards.clear()
    section.textContent = 'Backup status unavailable. Check the Pi backup service.'
  }
}
refresh()
setInterval(refresh,60000)
