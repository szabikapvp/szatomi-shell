.pragma library

// Reads a calculation the way it's written: 12*(3+4), 2^10, 20% of 340, 150 + 10%, sqrt(2), 5 km in mi.
// Gives a number, or null for anything that isn't a calculation. Never runs the text as code

const FUNCTIONS = { sqrt: Math.sqrt, sin: Math.sin, cos: Math.cos, tan: Math.tan, ln: Math.log, log: Math.log10, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil }
const CONSTANTS = { pi: Math.PI, e: Math.E }

// Units by what they measure, in one common unit
const UNITS = [
    { mm: 0.001, cm: 0.01, m: 1, km: 1000, in: 0.0254, inch: 0.0254, ft: 0.3048, yd: 0.9144, mi: 1609.344 },
    { mg: 0.001, g: 1, dkg: 10, kg: 1000, t: 1e6, oz: 28.349523125, lb: 453.59237 },
    { ml: 0.001, cl: 0.01, dl: 0.1, l: 1, cup: 0.2365882365, pt: 0.473176473, gal: 3.785411784 },
    { s: 1, sec: 1, min: 60, h: 3600, day: 86400, days: 86400, week: 604800, weeks: 604800 },
    { b: 1, kb: 1e3, mb: 1e6, gb: 1e9, tb: 1e12, kib: 1024, mib: 1048576, gib: 1073741824, tib: 1099511627776 },
    { "km/h": 1, mph: 1.609344, "m/s": 3.6, kn: 1.852 }
]

function calculate(text) {
    const input = text.trim().toLowerCase().replace(/^=/, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/,(?=\d)/g, ".")
    const converted = convert(input)
    if (converted) return converted
    if (!/\d/.test(input) && !/pi/.test(input)) return null
    // A number alone isn't a question
    if (/^[\d.\s]+$/.test(input)) return null
    try {
        const value = parse(input.replace(/%\s*of\b/g, "% *"))
        return value === null || !isFinite(value) ? null : { value: value, unit: "" }
    } catch (error) { return null }
}

function convert(input) {
    const match = input.match(/^([\d.+\-*/() ]+?)\s*([a-z°/]+)\s+(?:in|to|as)\s+([a-z°/]+)$/)
    if (!match) return null
    let amount
    try { amount = parse(match[1]) } catch (error) { return null }
    const from = match[2].replace("°", ""), to = match[3].replace("°", "")
    if (from == "c" && to == "f") return { value: amount * 9 / 5 + 32, unit: "°F" }
    if (from == "f" && to == "c") return { value: (amount - 32) * 5 / 9, unit: "°C" }
    const group = UNITS.find(units => units[from] !== undefined && units[to] !== undefined)
    return group ? { value: amount * group[from] / group[to], unit: to } : null
}

function parse(text) {
    const tokens = text.match(/\d+\.?\d*(?:e[+-]?\d+)?|\.\d+|[a-z]+|[-+*/^()%]/g) ?? []
    if (tokens.join("") != text.replace(/\s+/g, "")) return null
    let at = 0
    const peek = () => tokens[at]
    const take = expected => { if (tokens[at] !== expected) throw 0; at++ }

    // A percent after + or - is a part of what's before it: 150 + 10% is 165
    function sum() {
        let left = product()
        while (peek() == "+" || peek() == "-") {
            const sign = tokens[at++] == "+" ? 1 : -1
            const start = at
            const right = product()
            const percent = tokens[at - 1] == "%" && tokens.slice(start, at - 1).every(token => /^[\d.]+$/.test(token))
            left += sign * (percent ? left * right : right)
        }
        return left
    }
    function product() {
        let left = power()
        while (["*", "/"].includes(peek())) left = tokens[at++] == "*" ? left * power() : left / power()
        return left
    }
    function power() {
        const negative = peek() == "-"
        if (negative || peek() == "+") at++
        let base = atom()
        if (peek() == "^") { at++; base = Math.pow(base, power()) }
        return negative ? -base : base
    }
    function atom() {
        let value
        const token = tokens[at++]
        if (token == "(") { value = sum(); take(")") }
        else if (FUNCTIONS[token]) { take("("); value = FUNCTIONS[token](sum()); take(")") }
        else if (CONSTANTS[token] !== undefined) value = CONSTANTS[token]
        else if (/^[\d.]/.test(token ?? "")) value = parseFloat(token)
        else throw 0
        while (peek() == "%") { at++; value /= 100 }
        return value
    }
    const value = sum()
    return at == tokens.length ? value : null
}

// Without the noise of floating point, and with a space between thousands
function format(value) {
    const rounded = parseFloat(value.toPrecision(12))
    if (Math.abs(rounded) >= 1e15 || rounded != 0 && Math.abs(rounded) < 1e-6) return String(rounded)
    const [whole, part] = String(parseFloat(rounded.toFixed(8))).split(".")
    return whole.replace(/\B(?=(\d{3})+(?!\d))/g, " ") + (part ? "." + part : "")
}

// "timer 10", "timer 1:30", "timer 90 s", "timer 1 h pasta". Minutes and a name, or null
function timer(text) {
    const match = text.trim().match(/^timer\s+(?:(\d+):(\d\d)|(\d+(?:[.,]\d+)?)\s*(s|sec|seconds?|m|min|minutes?|h|hours?)?)(?:\s+(.*))?$/i)
    if (!match) return null
    const unit = (match[4] ?? "m")[0].toLowerCase()
    const minutes = match[1] ? parseInt(match[1]) * 60 + parseInt(match[2]) : parseFloat(match[3].replace(",", ".")) * { s: 1 / 60, m: 1, h: 60 }[unit]
    return minutes > 0 && minutes <= 1440 ? { minutes: minutes, name: match[5] ?? "" } : null
}

// What is typed into the timer itself: "10", "1:30", "90 s", "1 h pasta"
function length(text) { return timer("timer " + text) }

// "7", "7:30", "19.05", "7:30 pm" as [hours, minutes], or null
function clock(text) {
    const match = text.trim().match(/^(\d{1,2})(?:[:.](\d\d))?\s*(am|pm)?$/i)
    if (!match) return null
    let hours = parseInt(match[1])
    const minutes = parseInt(match[2] ?? "0")
    if (match[3]) { if (hours < 1 || hours > 12) return null; hours = hours % 12 + (match[3].toLowerCase() == "pm" ? 12 : 0) }
    return hours < 24 && minutes < 60 ? [hours, minutes] : null
}
