function terms(query) {
    return query.toLowerCase().match(/\S+/g) || []
}

function matchCost(text, term, fuzzy, marks) {
    const start = text.indexOf(term)
    if (start >= 0) {
        if (marks)
            for (let i = start; i < start + term.length; i++) marks[i] = true
        if (text === term) return 0
        return 1 + start / text.length
    }
    if (!fuzzy) return Infinity
    let pos = -1
    const hits = marks ? [] : null
    for (let i = 0; i < term.length; i++) {
        pos = text.indexOf(term[i], pos + 1)
        if (pos < 0) return Infinity
        if (hits) hits.push(pos)
    }
    if (hits)
        for (const hit of hits) marks[hit] = true
    return 3 + (pos + 1 - term.length) / text.length
}

function rowCost(row, words, fuzzy) {
    const label = row.label.toLowerCase()
    const keywords = (row.keywords || '').toLowerCase()
    const omarchy = row.type === 'omarchy'
    const labelWords = omarchy && fuzzy && label.includes(' ') ? label.split(' ') : null
    let cost = 0
    for (const word of words) {
        let best = matchCost(label, word, fuzzy && !labelWords)
        if (labelWords && best > 2)
            for (const part of labelWords)
                best = Math.min(best, matchCost(part, word, true))
        if (keywords && best > 2) {
            best = Math.min(best, 2 + matchCost(keywords, word, fuzzy && !omarchy))
            if (omarchy && best > 2)
                for (const alias of row.aliases)
                    best = Math.min(best, 2 + matchCost(alias, word, fuzzy))
        }
        if (best === Infinity) return Infinity
        cost += best
    }
    return cost
}

function search(rows, query, options) {
    options = options || {}
    const limit = options.limit === undefined ? 10 : Math.max(0, options.limit)
    const words = terms(query)
    const destination = words.filter(word => word !== 'omarchy').join(' ')
    const priority = { window: 0, web: 1, application: 4, system: 5, omarchy: 5 }
    const open = new Set()
    const matches = []
    for (let i = 0; i < rows.length; i++) {
        const row = rows[i]
        if (row.type === 'window' && options.currentOnly && !row.current) continue
        if (row.type === 'application' && open.has(row.appId)) continue
        const cost = words.length && row.type !== 'web' ? rowCost(row, words, options.fuzzy) : 0
        if (cost === Infinity) continue
        if (row.type === 'window' && row.appId) open.add(row.appId)
        let rank = priority[row.type]
        if (row.type === 'omarchy') {
            if (row.label.toLowerCase() === destination) rank = 2
            else if (!destination || row.aliases.includes(destination)) rank = 3
        }
        matches.push({ row: row, index: i, rank, cost: options.relevance ? cost : 0 })
    }
    matches.sort((a, b) => a.rank - b.rank ||
                           a.cost - b.cost || a.index - b.index)
    return matches.slice(0, limit).map(item => item.row)
}

function spans(label, query, fuzzy) {
    const text = label.toLowerCase()
    const marks = []
    for (const word of terms(query)) matchCost(text, word, fuzzy, marks)
    const result = []
    let offset = 0
    for (const character of label) {
        const width = character.toLowerCase().length
        const match = !!marks[offset] || (width > 1 && !!marks[offset + 1])
        const last = result[result.length - 1]
        if (last && last.match === match) last.text += character
        else result.push({ text: character, match: match })
        offset += width
    }
    return result
}

function webRequest(query, providers) {
    const parts = /^(\S+)\s+([\s\S]+)$/.exec(query.trim())
    if (!parts) return null
    const keyword = parts[1].toLowerCase()
    for (const provider of providers) {
        if (!provider || !provider.enabled || typeof provider.keyword !== 'string' ||
            provider.keyword.toLowerCase() !== keyword) continue
        const url = provider.url
        if (typeof url !== 'string' ||
            !/^https:\/\/[a-z0-9.-]+(?::\d+)?[/?#][^\s{}\\]*\{q\}[^\s{}\\]*$/i.test(url) ||
            url.indexOf('{q}') < 0) continue
        const value = parts[2]
        return { provider: provider, query: value, url: url.replace('{q}', encodeURIComponent(value)) }
    }
    return null
}

if (typeof module !== 'undefined')
    module.exports = { search: search, spans: spans, webRequest: webRequest }
