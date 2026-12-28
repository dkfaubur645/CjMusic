export class Song {
  id: number = -1;
  uri: string = '';
  folderUri: string = '';
  fileName: string = '';
  title: string = '';
  originalTitle: string = '';
  onlineMid: string = '';
  artist: string = '';
  album: string = '';
  durationMs: number = -1;
  size: number = 0;
  mtime: number = 0;
  suffix: string = '';
  coverPath: string = '';
  artworkUrl: string = '';
  hasLyric: boolean = false;
}

export class AlbumInfo {
  name: string = '';
  artist: string = '';
  songCount: number = 0;
  coverPath: string = '';
}

export class ArtistInfo {
  name: string = '';
  songCount: number = 0;
  albumCount: number = 0;
}

export class FolderInfo {
  uri: string = '';
  name: string = '';
  songCount: number = 0;
}

export class PlaylistInfo {
  id: number = 0;
  name: string = '';
  songCount: number = 0;
  cover: string = '';
}
