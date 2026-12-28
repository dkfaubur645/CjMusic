// Node 22.13+ 可运行。载入实际 ArkTS 业务代码，仅替换设备服务和响应式装饰器。
const { test } = require('node:test')
const assert = require('node:assert/strict')
const { stripTypeScriptTypes } = require('node:module')
const { readFileSync } = require('node:fs')
const { join } = require('node:path')

function load(name, symbol, deps = {}) {
  const file = join(__dirname, '../entry/src/main/ets', name + '.ets')
  const source = readFileSync(file, 'utf8')
    .replace(/^import .*$/gm, '')
    .replace(/^export /gm, '')
    .replace(/@ObservedV2|@Trace /g, '')
  const body = stripTypeScriptTypes(source, { mode: 'transform' })
  return new Function(...Object.keys(deps), body + '\nreturn ' + symbol)(...Object.values(deps))
}

const Song = load('model/Song', 'Song')
const Lyrics = load('media/Lyrics', 'Lyrics')
const SongSort = load('model/SongSort', 'SongSort', { intl: Intl })
const QueueState = load('player/QueueState', 'QueueState')
const PlayMode = load('model/PlayModels', 'PlayMode')
const tick = () => new Promise(resolve => setImmediate(resolve))
const track = (id, title, onlineMid = '') => Object.assign(new Song(), {
  id, title, onlineMid, uri: onlineMid ? '' : 'local/' + id, durationMs: 45000
})

test('歌词处理多时间戳、小数、全局偏移和纯文本', () => {
  const lines = Lyrics.parse('\uFEFF[ar:测试]\r\n[00:02.3][00:05.125]一\n[00:03.45]二\n[offset:+100]')
  assert.deepEqual(lines.map(l => l.time), [2200, 3350, 5025])
  assert.equal(Lyrics.active(lines, 2199), -1)
  assert.equal(Lyrics.active(lines, 2200), 0)
  assert.equal(Lyrics.active(lines, 5025), 2)
  assert.equal(Lyrics.active(lines, 4000), 1)
  assert.equal(Lyrics.active(Lyrics.parse('纯文本'), 1), -1)
  assert.deepEqual(Lyrics.parse(''), [])
})

test('中文自然排序、倒序和未知时长排末尾，原队列不变', () => {
  const songs = [track(1, '曲目10'), track(2, '曲目2'), track(3, '白云')]
  songs[1].durationMs = -1
  assert.deepEqual(SongSort.sorted(songs, 'title', false).map(s => s.id), [3, 2, 1])
  assert.deepEqual(SongSort.sorted(songs, 'added', true).map(s => s.id), [3, 2, 1])
  assert.equal(SongSort.sorted(songs, 'duration', true).at(-1).id, 2)
  assert.equal(songs[0].id, 1)
})

test('恢复时过滤失效文件和禁用的在线条目，重建随机顺序并保留本地改名', () => {
  const before = [track(7, '旧曲'), track(-1, '在线', 'mid'), track(9, '乱码')]
  const state = QueueState.snapshot(before, [1, 2, 0], 2, 16050)
  const local = [track(9, '新歌名')]
  const restored = QueueState.restore(state, local, true)
  assert.deepEqual(restored.order, [0, 1])
  assert.equal(restored.index, 1)
  assert.equal(restored.songs[1].title, '新歌名')
  assert.equal(restored.position, 16050)
  assert.equal(QueueState.restore(state, local, false).songs.length, 1)
  assert.equal(QueueState.restore(state, [], true).position, 0)
})

function playerFixture(resolvePlayUrl) {
  const plays = []
  const settings = { onlineEnabled: true, onlineApiUrl: 'https://test.invalid', onlineApiKey: '', onlineQuality: '128k' }
  const session = { init() {}, updateMetadata() {}, updatePlaybackState() {}, startBackground() {},
    stopBackground() {}, clear() {} }
  const Player = load('player/PlayerController', 'PlayerController', {
    OnlineSource: { resolvePlayUrl, clearCache() {} },
    PlayMode, QueueState, appSettingsState: settings,
    SettingsStore: { load: async () => settings, saveString: async () => {} },
    MediaSessionService: class { constructor() { return session } },
    PlayerEngine: class {
      constructor(callbacks) { this.callbacks = callbacks }
      async release() {}
      async load(uri, autoplay, position) {
        plays.push({ uri, autoplay, position })
        this.callbacks.onPrepared(45000)
        this.callbacks.onPlayingChanged(true)
      }
    }
  })
  const player = new Player()
  player.init({})
  return { player, plays, settings }
}

test('只解析当前歌曲，完成后逐首连播，快切时忽略过期结果', async () => {
  const pending = new Map()
  const { player, plays } = playerFixture((_api, _key, mid) =>
    new Promise(resolve => pending.set(mid, () => resolve({ url: 'https://test.invalid/' + mid, error: '' }))))
  player.play(['one', 'two', 'three'].map(mid => track(-1, mid, mid)), 0)
  await tick()
  assert.deepEqual([...pending.keys()], ['one'])
  player.next()
  await tick()
  pending.get('two')()
  await tick()
  pending.get('one')()
  await tick()
  assert.equal(plays.length, 1)
  assert.equal(plays[0].uri, 'https://test.invalid/two')
  player.engine.callbacks.onCompleted()
  await tick()
  pending.get('three')()
  await tick()
  assert.equal(plays[1].uri, 'https://test.invalid/three')
  assert.equal(player.queue[2].uri, '')
  player.disableOnline()
  assert.equal(player.current, null)
})

test('离线混合歌单跳过网络曲目，删除当前项后切换并清空', () => {
  const { player, plays, settings } = playerFixture(() => assert.fail('离线不应解析网络歌曲'))
  settings.onlineEnabled = false
  player.play([track(2, 'B'), track(-1, '在线', 'mid'), track(3, 'C')], 2)
  assert.equal(player.queue.length, 2)
  assert.equal(plays[0].uri, 'local/3')
  player.removeAt(1)
  assert.equal(player.current.title, 'B')
  player.removeAt(0)
  assert.equal(player.current, null)
  assert.equal(player.queue.length, 0)
})

test('旧曲库升级、重扫保留改名、歌单去重及删除清理', async () => {
  const { DatabaseSync } = require('node:sqlite')
  const db = new DatabaseSync(':memory:')
  const store = {
    executeSql(sql, args = []) { db.prepare(sql).run(...args) },
    querySql(sql, args = []) {
      const statement = db.prepare(sql)
      const keys = statement.columns().map(c => c.name)
      const rows = statement.all(...args)
      let row = -1
      return {
        goToNextRow: () => ++row < rows.length,
        getColumnIndex: name => keys.indexOf(name),
        getLong: i => rows[row][keys[i]],
        getString: i => rows[row][keys[i]],
        isColumnNull: i => rows[row][keys[i]] === null,
        close() {}
      }
    },
    insert(table, record) {
      const fields = Object.keys(record)
      const sql = 'INSERT INTO ' + table + '(' + fields.join(',') + ') VALUES (' + fields.map(() => '?').join(',') + ')'
      return db.prepare(sql).run(...Object.values(record)).lastInsertRowid
    },
    update(record, predicate) {
      const values = Object.keys(record).map(k => k + '=?').join(',')
      return db.prepare('UPDATE songs SET ' + values + ' WHERE ' + predicate.field + '=?')
        .run(...Object.values(record), predicate.value).changes
    }
  }
  const relationalStore = { RdbPredicates: class {
    equalTo(field, value) { this.field = field; this.value = value }
  } }
  const Database = load('data/Database', 'Database')
  Database.getStore = async () => store
  const LibraryRepository = load('data/LibraryRepository', 'LibraryRepository', { Database, Song, relationalStore })
  const lists = load('data/PlaylistRepository', 'PlaylistRepository', { Database, LibraryRepository, Song })
  try {
    await Database.createTables(store)
    db.exec('ALTER TABLE songs DROP COLUMN custom_title')
    const local = track(1, '原始标题')
    await LibraryRepository.upsertSong(null, local)
    await Database.createTables(store)
    await Database.createTables(store)
    await LibraryRepository.renameSong(null, 1, '手动修正')
    local.title = '重扫后的标签'
    await LibraryRepository.upsertSong(null, local)
    const playlist = await lists.save(null, '静音样本', 0)
    const online = track(-1, '网络曲目', 'sample')
    assert.equal(await lists.add(null, playlist, local), true)
    assert.equal(await lists.add(null, playlist, online), true)
    assert.equal(await lists.add(null, playlist, online), false)
    const items = await lists.songs(null, playlist)
    assert.deepEqual(items.map(i => i.title), ['手动修正', '网络曲目'])
    assert.equal(items[0].originalTitle, '重扫后的标签')
    await LibraryRepository.renameSong(null, 1, '')
    assert.equal((await lists.songs(null, playlist))[0].title, '重扫后的标签')
    await lists.deleteList(null, playlist)
    assert.equal(db.prepare('SELECT count(*) AS n FROM songs').get().n, 1)
    assert.equal(db.prepare('SELECT count(*) AS n FROM playlist_songs').get().n, 0)
    assert.equal(db.prepare('SELECT count(*) AS n FROM online_tracks').get().n, 0)
  } finally {
    db.close()
  }
})
