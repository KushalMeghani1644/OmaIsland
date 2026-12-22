// Classifies commands the plugin can run on the user's behalf into the
// destructive/disruptive actions that must be confirmed before they run.
// Kept dependency-free so the same rules are testable with node:test.

var WRAPPER_COMMANDS = {
  "omarchy-launch-floating-terminal-with-presentation": true,
  "omarchy-launch-floating-terminal": true,
  "omarchy-launch-tui": true,
  "xdg-terminal-exec": true
}

var PASSTHROUGH_COMMANDS = {
  sudo: true,
  doas: true,
  env: true,
  exec: true,
  nohup: true,
  command: true,
  time: true
}

var SYSTEM_ACTIONS = {
  shutdown: "shutdown",
  poweroff: "shutdown",
  halt: "shutdown",
  reboot: "reboot",
  firmware: "firmware",
  logout: "logout",
  suspend: "suspend",
  hibernate: "hibernate"
}

function basename(token) {
  var value = String(token || "")
  var slash = value.lastIndexOf("/")
  return slash >= 0 ? value.slice(slash + 1) : value
}

function tokenize(segment) {
  var out = []
  var current = ""
  var quote = ""
  var escaped = false
  for (var i = 0; i < segment.length; i++) {
    var ch = segment.charAt(i)
    if (escaped) {
      current += ch
      escaped = false
      continue
    }
    if (quote) {
      if (ch === quote) quote = ""
      else if (ch === "\\" && quote === '"') escaped = true
      else current += ch
      continue
    }
    if (ch === '"' || ch === "'") {
      quote = ch
      continue
    }
    if (ch === "\\") {
      escaped = true
      continue
    }
    if (/\s/.test(ch)) {
      if (current !== "") {
        out.push(current)
        current = ""
      }
      continue
    }
    current += ch
  }
  if (current !== "") out.push(current)
  return out
}

function splitCommands(command) {
  var parts = []
  var current = ""
  var quote = ""
  var escaped = false
  function push() {
    var trimmed = current.trim()
    if (trimmed !== "") parts.push(trimmed)
    current = ""
  }
  for (var i = 0; i < command.length; i++) {
    var ch = command.charAt(i)
    if (escaped) {
      current += ch
      escaped = false
      continue
    }
    if (quote) {
      current += ch
      if (ch === quote) quote = ""
      else if (ch === "\\" && quote === '"') escaped = true
      continue
    }
    if (ch === '"' || ch === "'") {
      quote = ch
      current += ch
      continue
    }
    if (ch === "\\") {
      escaped = true
      current += ch
      continue
    }
    if (ch === ";" || ch === "\n" || ch === "&" || ch === "|") {
      push()
      // Skip the second character of && and ||.
      if ((ch === "&" || ch === "|") && command.charAt(i + 1) === ch) i++
      continue
    }
    current += ch
  }
  push()
  return parts
}

function expandLeadingArgument(list) {
  if (list.length === 0) return list
  var first = list[0]
  if (/\s/.test(first) && /^[A-Za-z0-9_.\/-]+\s/.test(first)) {
    var expanded = tokenize(first)
    if (expanded.length > 0) return expanded.concat(list.slice(1))
  }
  return list
}

function stripWrappers(words) {
  var list = words.slice()
  for (var guard = 0; guard < 24 && list.length > 0; guard++) {
    var token = list[0]
    // Environment assignments such as FOO=bar before the command.
    if (/^[A-Za-z_][A-Za-z0-9_]*=/.test(token)) {
      list.shift()
      continue
    }
    var name = basename(token)
    if (PASSTHROUGH_COMMANDS[name]) {
      list.shift()
      while (list.length > 0 && (list[0].charAt(0) === "-" || /^[A-Za-z_][A-Za-z0-9_]*=/.test(list[0]))) list.shift()
      continue
    }
    if (WRAPPER_COMMANDS[name]) {
      list.shift()
      while (list.length > 0 && list[0].charAt(0) === "-") list.shift()
      list = expandLeadingArgument(list)
      continue
    }
    if (name === "uwsm-app") {
      list.shift()
      if (list[0] === "--") list.shift()
      continue
    }
    break
  }
  return list
}

function firstActionArgument(args) {
  for (var i = 0; i < args.length; i++) {
    var arg = String(args[i])
    if (arg.charAt(0) !== "-") return arg
  }
  return ""
}

function classifyWords(words) {
  var list = stripWrappers(words)
  if (list.length === 0) return ""
  var exe = basename(list[0])
  var args = list.slice(1).map(function(value) { return String(value) })

  if (exe === "bash" || exe === "sh" || exe === "zsh" || exe === "dash") {
    for (var i = 0; i < args.length; i++) {
      var arg = args[i]
      if (arg === "--") break
      if (arg.charAt(0) === "-" && /^-[A-Za-z]*c[A-Za-z]*$/.test(arg) && args[i + 1] !== undefined) {
        return classifyCommand(args[i + 1])
      }
    }
    return ""
  }

  if (exe === "omarchy-system") {
    return SYSTEM_ACTIONS[firstActionArgument(args)] || ""
  }
  if (exe === "omarchy-system-factory-reset") return "factoryReset"
  if (exe === "omarchy-snapshot") {
    var snapshotAction = firstActionArgument(args)
    return snapshotAction === "restore" || snapshotAction === "boot" ? "snapshot" : ""
  }
  if (exe === "omarchy") {
    var first = firstActionArgument(args)
    if (first === "system") return SYSTEM_ACTIONS[firstActionArgument(args.slice(args.indexOf(first) + 1))] || ""
    if (OBJECT_ACTIONS[first]) return OBJECT_ACTIONS[first]
    if (first === "setup") {
      var rest = args.slice(args.indexOf(first) + 1).filter(function(value) { return value.charAt(0) !== "-" })
      if (rest[0] === "factory" && rest[1] === "reset") return "factoryReset"
    }
    return ""
  }
  if (exe === "systemctl") {
    if (args.indexOf("--firmware-setup") >= 0) return "firmware"
    var action = firstActionArgument(args)
    if (action === "reboot") return "reboot"
    if (action === "poweroff" || action === "shutdown" || action === "halt") return "shutdown"
    if (action === "suspend" || action === "suspend-then-hibernate") return "suspend"
    if (action === "hibernate" || action === "hybrid-sleep") return "hibernate"
    return ""
  }
  if (exe === "shutdown" || exe === "reboot" || exe === "poweroff" || exe === "halt") {
    if (exe === "reboot") return args.indexOf("--firmware-setup") >= 0 ? "firmware" : "reboot"
    if (exe === "shutdown" && (args.indexOf("-r") >= 0 || args.indexOf("--reboot") >= 0)) return "reboot"
    return "shutdown"
  }
  if (exe === "uwsm" && firstActionArgument(args) === "stop") return "logout"
  if (exe === "loginctl") {
    var loginctlAction = firstActionArgument(args)
    if (/^(terminate|kill)-(session|user)$/.test(loginctlAction)) return "logout"
    return ""
  }
  if (exe === "hyprctl" && firstActionArgument(args) === "dispatch") {
    var dispatchAction = args[args.indexOf("dispatch") + 1]
    if (dispatchAction === "exit") return "logout"
    return ""
  }
  return ""
}

var OBJECT_ACTIONS = {
  shutdown: "shutdown",
  poweroff: "shutdown",
  reboot: "reboot",
  firmware: "firmware",
  logout: "logout",
  suspend: "suspend",
  hibernate: "hibernate"
}

function classifyCommand(command) {
  var raw = String(command === undefined || command === null ? "" : command)
  if (!raw.trim()) return ""
  var segments = splitCommands(raw)
  for (var i = 0; i < segments.length; i++) {
    var kind = classifyWords(tokenize(segments[i]))
    if (kind) return kind
  }
  return ""
}

function classifyArgv(argv) {
  if (typeof argv === "string") return classifyCommand(argv)
  if (!argv || typeof argv.length !== "number") return ""
  var list = []
  for (var i = 0; i < argv.length; i++) list.push(String(argv[i]))
  return classifyWords(list)
}

function classifyEntry(entry) {
  if (!entry) return ""
  return classifyCommand(entry.action || "")
}

if (typeof module !== "undefined") {
  module.exports = {
    classifyCommand: classifyCommand,
    classifyArgv: classifyArgv,
    classifyEntry: classifyEntry
  }
}
