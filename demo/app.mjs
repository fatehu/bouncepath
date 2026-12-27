import { example, solve, fire } from '../_build/js/release/build/bridge/bridge.js'

const $ = id => document.getElementById(id)
const canvas = $('table')
const ctx = canvas.getContext('2d')
const turn = 2 * Math.PI
const deg = angle => (angle * 360 / turn % 360 + 360) % 360
const disc = ([x, y], radius) => ({ center: { x, y }, radius })
function scene(rails, start, distance, targets, obstacles, mirror) {
  const data = JSON.parse(example())
  data.rails = rails
  data.bins = 1440
  data.targets = targets.map(t => disc(t, 17))
  data.bumpers = obstacles.map(o => disc(o, 33))
  Object.assign(data.launch, { origin: { x: start[0], y: start[1] }, distance, mirror })
  return data
}
const presets = [
  JSON.parse(example()),
  scene(['Rect', 310, 220], [-180, 106], 590,
    [[-184, -137], [-42, 57], [79, -124], [218, 98], [34, 154]], [[-88, -58], [156, -6]], false),
  scene(['Ring', 286], [-135, 128], 840,
    [[-182, -81], [182, -81], [88, -188], [-88, -188], [0, 163]], [[0, -24]], true)
]
const buttons = Array.from(document.querySelectorAll('[data-case]'))
let level, source, report, shot, angle, transform, timer = 0, animation = 0
const palette = ['#aff56c', '#8fdafc']
function note(message) {
  $('error').hidden = !message
  $('error').textContent = message
}
function loadScene(text, preset) {
  const result = JSON.parse(solve(text))
  if (result.error) {
    note('场景未应用 · ' + result.error)
    return
  }
  level = JSON.parse(text)
  source = JSON.stringify(level, null, 2)
  report = result
  $('source').value = source
  buttons.forEach((b, i) => b.setAttribute('aria-pressed', i === preset))
  $('bins').textContent = report.bins + ' 个方向'
  $('min').textContent = report.plan ? report.plan.length : '—'
  $('win').textContent = report.windows.length
  const aims = $('aims')
  aims.replaceChildren()
  if (!report.plan) {
    aims.textContent = '未覆盖目标 ' + report.missing.map(x => x + 1).join('、')
  } else if (!report.plan.length) {
    aims.textContent = '没有待命中目标'
  } else {
    report.plan.forEach((aim, i) => {
      const b = document.createElement('button')
      b.textContent = '#' + (i + 1) + ' · ' + deg(aim.angle).toFixed(2) + '°'
      b.title = '命中目标 ' + aim.targets.map(x => x + 1).join('、')
      b.onclick = () => setAngle(aim.angle)
      aims.append(b)
    })
  }
  const list = $('counts')
  list.replaceChildren()
  report.counts.forEach((count, i) => {
    const row = document.createElement('div')
    row.className = 'count'
    row.title = count + ' / ' + report.bins + ' 个采样方向命中'
    const label = document.createElement('span')
    label.textContent = '目标 ' + (i + 1)
    const bar = document.createElement('div')
    bar.className = 'track'
    const fill = document.createElement('div')
    const percent = count / report.bins * 100
    fill.style.width = percent + '%'
    bar.append(fill)
    const value = document.createElement('span')
    value.textContent = percent.toFixed(1) + '%'
    row.append(label, bar, value)
    list.append(row)
  })
  restoreAim()
}
function restoreAim() {
  setAngle(report.plan?.length ? report.plan[0].angle : level.phase)
}
function setAngle(a) {
  const next = JSON.parse(fire(source, a))
  if (next.error) {
    note(next.error)
    return
  }
  note('')
  cancelAnimationFrame(animation)
  timer = 0
  shot = next
  angle = a
  $('degrees').textContent = deg(a).toFixed(2) + '°'
  $('angle').value = deg(a)
  $('hits').textContent = '命中 ' + shot.entries.length + ' / ' + level.targets.length
  $('details').textContent = shot.complete
    ? '行程 ' + shot.paths.map(p => p.length.toFixed(1)).join(' + ') + '　·　接触 ' +
      shot.paths.reduce((n, p) => n + p.legs.filter(l => l.surface !== undefined).length, 0) + ' 次'
    : '达到反弹上限，路径已截断'
  Array.from($('aims').children).forEach((b, i) => {
    b.setAttribute('aria-pressed', Math.abs(Math.sin((report.plan[i].angle - a) / 2)) < 1e-8)
  })
  draw()
}
function line(a, b, color, width, dash = []) {
  ctx.setLineDash(dash)
  ctx.beginPath()
  ctx.moveTo(a.x, a.y)
  ctx.lineTo(b.x, b.y)
  ctx.strokeStyle = color
  ctx.lineWidth = width
  ctx.stroke()
  ctx.setLineDash([])
}
function circle(p, r, fill, edge, width) {
  ctx.beginPath()
  ctx.arc(p.x, p.y, r, 0, turn)
  if (fill) { ctx.fillStyle = fill; ctx.fill() }
  if (edge) { ctx.strokeStyle = edge; ctx.lineWidth = width; ctx.stroke() }
}
function draw(now = performance.now()) {
  if (!shot) return
  const w = canvas.clientWidth, h = canvas.clientHeight
  if (!w || !h) return
  const dpr = Math.min(2, devicePixelRatio)
  const width = Math.round(w * dpr), height = Math.round(h * dpr)
  if (width !== canvas.width || height !== canvas.height) {
    canvas.width = width
    canvas.height = height
  }
  ctx.setTransform(width / w, 0, 0, height / h, 0, 0)
  ctx.clearRect(0, 0, w, h)
  for (let x = w / 2 % 19; x < w; x += 19) {
    for (let y = h / 2 % 19; y < h; y += 19) {
      ctx.fillStyle = '#293640'
      ctx.fillRect(x, y, 1.2, 1.2)
    }
  }
  const [shape, rx, ry = rx] = level.rails
  const scale = Math.min((w - 38) / (2 * rx), (h - 30) / (2 * ry))
  transform = { w, h, scale }
  ctx.translate(w / 2, h / 2)
  ctx.scale(scale, scale)
  const pixel = 1 / scale
  ctx.lineCap = 'round'
  const rail = new Path2D()
  if (shape === 'Ring') rail.arc(0, 0, rx, 0, turn)
  else rail.rect(-rx, -ry, rx * 2, ry * 2)
  ctx.fillStyle = '#1a31397a'
  ctx.fill(rail)
  ctx.lineWidth = 7 * pixel
  ctx.strokeStyle = '#31424e'
  ctx.stroke(rail)
  ctx.lineWidth = 1.6 * pixel
  ctx.strokeStyle = '#93aab9'
  ctx.stroke(rail)
  line({ x: -rx, y: 0 }, { x: rx, y: 0 }, '#465860', pixel, [4 * pixel, 5 * pixel])
  line({ x: 0, y: -ry }, { x: 0, y: ry }, '#465860', pixel, [4 * pixel, 5 * pixel])
  for (const b of level.bumpers) {
    circle(b.center, b.radius, '#485a70', '#8597b0', 2 * pixel)
    circle(b.center, b.radius * .7, '#3e5064', '#687e98', 1.5 * pixel)
  }
  const length = Math.max(...shot.paths.map(p => p.length))
  const progress = timer ? Math.min(1, Math.max(0, (now - timer) / 1750)) : 1
  const distance = progress * length
  const lit = new Set(shot.entries.filter(e => e.hit.distance <= distance).map(e => e.hit.target))
  const positions = []
  shot.paths.forEach((p, k) => {
    const color = palette[k]
    let point = p.legs[0].start
    for (const leg of p.legs) {
      line(leg.start, leg.end, color + '75', 1.55 * pixel, [5 * pixel, 6 * pixel])
      if (leg.offset > distance) continue
      const d = Math.min(distance - leg.offset, leg.length)
      point = { x: leg.start.x + d * leg.direction.x, y: leg.start.y + d * leg.direction.y }
      line(leg.start, point, color + '1f', 9 * pixel)
      line(leg.start, point, color, 2 * pixel)
      if (leg.surface !== undefined && d >= leg.length) circle(leg.end, 4 * pixel, color)
    }
    const start = p.legs[0].start
    circle(start, Math.max(6 * pixel, level.radius), '#172429', color, 2 * pixel)
    circle(start, 3 * pixel, color)
    positions.push(point)
  })
  level.targets.forEach((t, i) => {
    const color = lit.has(i) ? palette[0] : '#ffb25b'
    circle(t.center, t.radius + level.radius, color + '0e', color + '44', pixel)
    circle(t.center, Math.max(9 * pixel, t.radius), lit.has(i) ? color : '#392b24', color, 2 * pixel)
    ctx.fillStyle = lit.has(i) ? '#121c17' : color
    ctx.font = '700 ' + (13 * pixel) + 'px system-ui'
    ctx.textAlign = 'center'
    ctx.textBaseline = 'middle'
    ctx.fillText(i + 1, t.center.x, t.center.y)
  })
  positions.forEach((p, k) => {
    if (timer) circle(p, Math.max(5 * pixel, level.radius), palette[k] + 'bb', '#fff', 2 * pixel)
    else circle(p, 4 * pixel, '#142227', '#fff', 2 * pixel)
  })
  if (timer && progress >= 1) timer = 0
}
function frame(now) {
  draw(now)
  if (timer) animation = requestAnimationFrame(frame)
}
$('play').onclick = () => {
  cancelAnimationFrame(animation)
  timer = performance.now()
  animation = requestAnimationFrame(frame)
}
$('angle').oninput = e => setAngle(Number(e.target.value) * turn / 360)
$('reset').onclick = restoreAim
$('apply').onclick = () => loadScene($('source').value, -1)
$('discard').onclick = () => { $('source').value = source; note('') }
$('json').onclick = () => {
  const a = document.createElement('a')
  const blob = new Blob([JSON.stringify({ level, report, angle, shot }, null, 2)], { type: 'application/json' })
  a.href = URL.createObjectURL(blob)
  a.download = 'bouncepath-report.json'
  a.click()
  setTimeout(() => URL.revokeObjectURL(a.href), 1000)
}
buttons.forEach((b, i) => { b.onclick = () => loadScene(JSON.stringify(presets[i]), i) })
function aim(e) {
  const area = canvas.getBoundingClientRect()
  const { w, h, scale } = transform, p = level.launch.origin
  const x = (e.clientX - area.left - w / 2) / scale - p.x
  const y = (e.clientY - area.top - h / 2) / scale - p.y
  if (Math.hypot(x, y) * scale > 3) setAngle(Math.atan2(y, x))
}
canvas.onpointerdown = e => {
  if (!e.isPrimary) return
  canvas.setPointerCapture(e.pointerId)
  aim(e)
}
canvas.onpointermove = e => { if (canvas.hasPointerCapture(e.pointerId)) aim(e) }
loadScene(example(), 0)
new ResizeObserver(() => draw()).observe(canvas)
