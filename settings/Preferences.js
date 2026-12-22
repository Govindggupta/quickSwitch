var numbers = {
  limit: { min: 1, max: 50, initial: 10 },
  widthPercent: { min: 20, max: 100, initial: 40 },
  fontSize: { min: 10, max: 64, initial: 20 },
  iconSize: { min: 0, max: 96, initial: 25 },
  delayMs: { min: 0, max: 5000, initial: 200, step: 50 }
}

var choices = {
  animations: ["minimal", "off"],
  directKeys: ["off", "functions", "numbers"]
}

var flags = {
  fuzzy: false, relevance: false, currentOnly: false, workspaceNumbers: false,
  activeMonitor: false, instant: false, showOriginal: false, showExecutable: false,
  webEnabled: true, systemEnabled: true
}

var maxProviders = 50

function defaultProviders() {
  return [
    ["ddg", "DuckDuckGo", "https://duckduckgo.com/?q={q}"],
    ["gh", "GitHub", "https://github.com/search?q={q}"],
    ["so", "Stack Overflow", "https://stackoverflow.com/search?q={q}"],
    ["wiki", "Wikipedia", "https://en.wikipedia.org/w/index.php?search={q}"],
    ["r", "Reddit", "https://www.reddit.com/search/?q={q}"],
    ["amz", "Amazon", "https://www.amazon.com/s?k={q}"],
    ["g", "Google", "https://www.google.com/search?q={q}"],
    ["gi", "Google Images", "https://www.google.com/search?tbm=isch&q={q}"],
    ["yt", "YouTube", "https://www.youtube.com/results?search_query={q}"],
    ["maps", "Google Maps", "https://www.google.com/maps/search/{q}"]
  ].map(function(row) {
    return { keyword: row[0], title: row[1], url: row[2], enabled: true }
  })
}

function providerError(candidate, providers, index) {
  if (!candidate || typeof candidate.keyword !== "string" || !/^[a-zA-Z0-9_-]{1,24}$/.test(candidate.keyword))
    return "error.keyword"
  if (providers.some(function(p, i) { return i !== index && p.keyword === candidate.keyword.toLowerCase() }))
    return "error.duplicate"
  if (typeof candidate.title !== "string" || !candidate.title.trim() || candidate.title.length > 80 || /[\x00-\x1f]/.test(candidate.title))
    return "error.title"
  var url = candidate.url
  if (typeof url !== "string" || url.length > 2048 || !url.includes("{q}") || /[\s\\\x00-\x1f\x7f<>"']/.test(url)
      || !/^https:\/\/[a-z0-9-]+(?:\.[a-z0-9-]+)*(?::\d{1,5})?[/?][^{}]*\{q\}[^{}]*$/i.test(url))
    return "error.url"
  return ""
}

function normalize(raw) {
  var source = raw && typeof raw === "object" ? raw : {}
  var result = {}
  for (var flag in flags)
    result[flag] = typeof source[flag] === "boolean" ? source[flag] : flags[flag]
  for (var key in numbers) {
    var spec = numbers[key]
    var n = source[key]
    result[key] = typeof n === "number" && isFinite(n)
      ? Math.min(spec.max, Math.max(spec.min, Math.round(n))) : spec.initial
  }
  for (var name in choices)
    result[name] = choices[name].indexOf(source[name]) >= 0 ? source[name] : choices[name][0]

  var providers = []
  if (Array.isArray(source.providers)) {
    source.providers.slice(0, maxProviders).forEach(function(item) {
      if (!providerError(item, providers, -1))
        providers.push({ keyword: item.keyword.toLowerCase(), title: item.title.trim(), url: item.url, enabled: item.enabled === undefined || item.enabled === true })
    })
  } else {
    providers = defaultProviders()
  }
  result.providers = providers
  return result
}

if (typeof module !== "undefined")
  module.exports = { normalize, providerError }
