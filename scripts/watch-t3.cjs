const { spawn } = require('node:child_process')
const { homedir } = require('node:os')
const path = require('node:path')
const { DatabaseSync } = require('node:sqlite')
const { parseArgs } = require('node:util')

const { values: options } = parseArgs({
  options: { db: { type: 'string' }, once: { type: 'boolean' } },
})

const databasePath = options.db ?? path.join(homedir(), '.t3', 'userdata', 'statev2.sqlite')
const minimumTurnMs = 10_000
const overlapMs = 60_000

function play(cue) {
  const child = spawn('powershell.exe', [
    '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
    '-File', path.join(__dirname, 'cuelume.ps1'), '-Cue', cue,
  ], { windowsHide: true, stdio: ['ignore', 'ignore', 'inherit'] })
  child.on('error', error => console.error(`Cuelume audio: ${error.message}`))
  child.on('exit', code => {
    if (code) console.error(`Cuelume audio exited with code ${code}.`)
  })
}

function watch() {
  const db = new DatabaseSync(databasePath, { readOnly: true })
  db.exec('PRAGMA busy_timeout = 500')
  const query = db.prepare(`
    SELECT 'ready' AS cue, run.run_id AS id, run.completed_at AS at,
           json_extract(run.payload_json, '$.startedAt') AS started
    FROM orchestration_v2_projection_runs run
    JOIN orchestration_v2_projection_threads thread USING (thread_id)
    WHERE run.status = 'completed' AND run.completed_at > ?
      AND thread.deleted_at IS NULL
      AND json_extract(thread.payload_json, '$.lineage.relationshipToParent') IS NOT 'subagent'
    UNION ALL
    SELECT 'attention', request.runtime_request_id, request.created_at, NULL
    FROM orchestration_v2_projection_runtime_requests request
    JOIN orchestration_v2_projection_threads thread USING (thread_id)
    WHERE request.status = 'pending' AND request.kind <> 'user_input'
      AND request.created_at > ? AND thread.deleted_at IS NULL
      AND json_extract(thread.payload_json, '$.lineage.relationshipToParent') IS NOT 'subagent'
    ORDER BY at, id
  `)

  const startedAt = Date.now()
  let previousPoll = startedAt
  let seen = new Set()
  function poll() {
    const now = Date.now()
    // Re-read an overlap so a timestamp assigned before a transaction commits is still found.
    const since = new Date(Math.max(startedAt, previousPoll - overlapMs)).toISOString()
    const rows = query.all(since, since)
    const nextSeen = new Set()
    for (const row of rows) {
      const key = `${row.cue}:${row.id}`
      nextSeen.add(key)
      if (seen.has(key)) continue
      if (row.cue === 'ready' &&
          (!row.started || !(Date.parse(row.at) - Date.parse(row.started) >= minimumTurnMs))) continue
      play(row.cue)
    }
    seen = nextSeen
    previousPoll = Math.max(previousPoll, now)
  }

  if (options.once) {
    query.all(new Date(startedAt).toISOString(), new Date(startedAt).toISOString())
    db.close()
    console.log('Cuelume can read the T3 Code run and approval projections.')
    return
  }

  console.log(`Watching T3 Code at ${databasePath}. Press Ctrl+C to stop.`)
  const timer = setInterval(() => {
    try {
      poll()
    } catch (error) {
      // SQLite can be busy while T3 Code is writing or checkpointing its database.
      if (error.errcode === 5 || error.errcode === 6) return
      clearInterval(timer)
      db.close()
      console.error(`Cuelume could not read T3 Code state: ${error.message}`)
      process.exitCode = 1
    }
  }, 1000)
  process.once('SIGINT', () => {
    clearInterval(timer)
    db.close()
  })
}

try {
  watch()
} catch (error) {
  console.error(`Cuelume could not open T3 Code state at ${databasePath}: ${error.message}`)
  process.exitCode = 1
}
