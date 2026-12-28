import { Song } from '../model/Song';

export class QueueState {
  ids: number[] = [];
  online: Song[] = [];
  order: number[] = [];
  index: number = -1;
  position: number = 0;

  static snapshot(queue: Song[], order: number[], index: number, position: number): string {
    const state = new QueueState();
    for (const song of queue) {
      if (song.onlineMid !== '') {
        // 在线条目只保存元数据，链接在播放前重新解析。
        state.online.push(song);
        state.ids.push(-state.online.length);
      } else {
        state.ids.push(song.id);
      }
    }
    state.index = index;
    state.position = Math.floor(position);
    state.order = order;
    return JSON.stringify(state);
  }

  static restore(json: string, library: Song[], onlineEnabled: boolean): RestoredQueue {
    const result = new RestoredQueue();
    if (json === '') {
      return result;
    }
    const state = JSON.parse(json) as QueueState;
    const byId = new Map<number, Song>();
    for (const s of library) {
      byId.set(s.id, s);
    }
    const remap = new Map<number, number>();
    for (let i = 0; i < state.ids.length; i++) {
      const id = state.ids[i];
      const song = id > 0 ? byId.get(id) : (onlineEnabled ? state.online[-id - 1] : undefined);
      if (song !== undefined) {
        remap.set(i, result.songs.length);
        result.songs.push(song);
      }
    }
    const index = remap.get(state.index);
    if (index !== undefined) {
      result.index = index;
      result.position = Math.max(0, state.position);
    }
    const visited = new Set<number>();
    for (const original of state.order) {
      const mapped = remap.get(original);
      if (mapped !== undefined && !visited.has(mapped)) {
        result.order.push(mapped);
        visited.add(mapped);
      }
    }
    return result;
  }
}

export class RestoredQueue {
  songs: Song[] = [];
  index: number = 0;
  position: number = 0;
  order: number[] = [];
}
