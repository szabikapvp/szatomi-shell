.pragma library

// The rules of the board. A layout is a list of { type, x, y, w, h } in cells

function overlaps(a, b) { return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h }

// Inside the board and clear of every other box
function fits(box, layout, columns, rows) {
    return box.x >= 0 && box.y >= 0 && box.x + box.w <= columns && box.y + box.h <= rows
        && !layout.some(other => other.type != box.type && overlaps(box, other))
}

// The sizes, the ones most like a wanted one first
function nearest(sizes, w, h) {
    const far = size => Math.hypot(size[0] - w, size[1] - h)
    return sizes.slice().sort((a, b) => far(a) - far(b))
}

// Known boxes once each, at a size they have and on free cells. One that doesn't fit where it was goes to the first
// place it fits, so a narrower board loses as little as possible. `lost` are those with no place at all
function clean(saved, find, columns, rows, free) {
    const layout = [], homeless = []
    for (const one of saved) {
        const entry = find(one.type)
        if (!entry || layout.concat(homeless).some(other => other.type == one.type)) continue
        const box = { type: one.type, x: one.x, y: one.y, w: one.w, h: one.h }
        const known = entry.sizes.some(size => size[0] == box.w && size[1] == box.h)
        if (known && fits(box, layout, columns, rows)) layout.push(box)
        else homeless.push(box)
    }
    for (const box of homeless) {
        const place = spot(box.type, nearest(find(box.type).sizes, box.w, box.h), layout, columns, rows)
        if (place) layout.push(place)
    }
    return free ? layout : pack(layout)
}

// Rows with nothing in them close up
function pack(layout) {
    let out = layout.slice()
    const last = Math.max(0, ...out.map(box => box.y + box.h))
    for (let y = last - 1; y >= 0; y--)
        if (!out.some(box => box.y <= y && box.y + box.h > y)) out = out.map(box => box.y > y ? Object.assign({}, box, { y: box.y - 1 }) : box)
    return out
}

function spot(type, sizes, layout, columns, rows) {
    for (const size of sizes)
        for (let y = 0; y + size[1] <= rows; y++)
            for (let x = 0; x + size[0] <= columns; x++) {
                const box = { type: type, x: x, y: y, w: size[0], h: size[1] }
                if (fits(box, layout, columns, rows)) return box
            }
    return null
}

// The layout with a box moved to a place, or null. The boxes in its way go where it came from if they fit there,
// otherwise they move down
function move(layout, box, columns, rows) {
    const from = layout.find(one => one.type == box.type)
    const target = Object.assign({}, box, { x: Math.max(0, Math.min(columns - box.w, box.x)), y: Math.max(0, Math.min(rows - box.h, box.y)) })
    const others = layout.filter(one => one.type != box.type)
    const inWay = others.filter(one => overlaps(one, target))
    if (inWay.length == 0) return others.concat([target])

    if (from) {
        // Same area: they swap, however many small ones it is
        const dx = from.x - target.x, dy = from.y - target.y
        const swapped = inWay.map(one => Object.assign({}, one, { x: one.x + dx, y: one.y + dy }))
        const rest = others.filter(one => !inWay.includes(one)).concat([target])
        if (swapped.every(one => fits(one, rest, columns, rows))) return rest.concat(swapped)
    }
    const placed = others.filter(one => !inWay.includes(one)).concat([target])
    for (const one of inWay.sort((a, b) => a.y - b.y)) {
        let next = Object.assign({}, one)
        while (!fits(next, placed, columns, rows + 4)) if (++next.y > rows + 4) return null
        if (next.y + next.h > rows) return null
        placed.push(next)
    }
    return placed
}

// The layout with a box at the size nearest to the wanted one that has room
function resize(layout, type, sizes, w, h, columns, rows) {
    const box = layout.find(one => one.type == type)
    for (const size of nearest(sizes, w, h)) {
        if (box.x + size[0] > columns) continue
        const next = move(layout, Object.assign({}, box, { w: size[0], h: size[1] }), columns, rows)
        if (next) return next
    }
    return layout
}

// The next size up or down. It gets longer the way it lies, and only turns when there is no other one
function step(sizes, w, h, up) {
    const area = size => size[0] * size[1], now = w * h
    const others = sizes.filter(size => up ? area(size) >= now : area(size) <= now).filter(size => size[0] != w || size[1] != h)
    const along = others.filter(size => up ? size[0] >= w && size[1] >= h : size[0] <= w && size[1] <= h)
    return (along.length > 0 ? along : others).sort((a, b) => up ? area(a) - area(b) : area(b) - area(a))[0] ?? null
}
