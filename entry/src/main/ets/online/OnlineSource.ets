import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppLog } from '../common/AppLog';

/**
 * 在线搜索结果条目（QQ 音乐元数据，播放地址由 keep-alive 音源解析）。
 */
export class OnlineSong {
  songMid: string = '';
  title: string = '';
  artist: string = '';
  album: string = '';
  albumMid: string = '';
  durationMs: number = 0;
  artworkUrl: string = '';
}

export class OnlineSearchResult {
  songs: OnlineSong[] = [];
  error: string = '';
}

export class OnlineUrlResult {
  url: string = '';
  error: string = '';
}

class ResolveCacheEntry {
  url: string = '';
  expireAtMs: number = 0;
}

interface QqSingerRaw {
  name?: string;
}

interface QqAlbumRaw {
  mid?: string;
  name?: string;
}

interface QqSongRaw {
  mid?: string;
  name?: string;
  singer?: QqSingerRaw[];
  album?: QqAlbumRaw;
  interval?: number;
}

interface QqSongListRaw {
  list?: QqSongRaw[];
}

interface QqBodyRaw {
  song?: QqSongListRaw;
}

interface QqDataRaw {
  body?: QqBodyRaw;
}

interface QqReqOneRaw {
  code?: number;
  data?: QqDataRaw;
}

interface QqSearchResp {
  req_1?: QqReqOneRaw;
}

interface QqCommReq {
  ct: number;
  cv: number;
}

interface QqParamReq {
  search_type: number;
  query: string;
  page_num: number;
  num_per_page: number;
}

interface QqReqOne {
  method: string;
  module: string;
  param: QqParamReq;
}

interface QqSearchRequest {
  comm: QqCommReq;
  req_1: QqReqOne;
}

interface LxUrlResp {
  code?: number;
  msg?: string;
  data?: string;
  url?: string;
}

/**
 * 在线音源客户端：
 * 1. 搜索：QQ 官方搜索接口（仅元数据，不含播放地址）；
 * 2. 解析：keep-alive 协议 `GET {API}/url/tx/{songMid}/{quality}`，需 `X-Request-Key` 头。
 * 公共实例限流严格，逐首按需解析，禁止批量请求；
 * 解析结果带 LRU+TTL 缓存（key=songMid|quality），避免频繁切歌反复请求音源。
 */
export class OnlineSource {
  private static readonly SEARCH_URL: string = 'https://u.y.qq.com/cgi-bin/musicu.fcg';
  private static readonly RESOLVE_CACHE_TTL_MS: number = 10 * 60 * 1000;
  private static readonly RESOLVE_CACHE_MAX: number = 32;
  private static resolveCache: Map<string, ResolveCacheEntry> = new Map<string, ResolveCacheEntry>();

  static clearCache(): void {
    OnlineSource.resolveCache.clear();
  }

  private static getCachedUrl(cacheKey: string): string {
    const cached = OnlineSource.resolveCache.get(cacheKey);
    if (cached === undefined) {
      return '';
    }
    if (Date.now() >= cached.expireAtMs) {
      OnlineSource.resolveCache.delete(cacheKey);
      return '';
    }
    OnlineSource.resolveCache.delete(cacheKey);
    OnlineSource.resolveCache.set(cacheKey, cached);
    return cached.url;
  }

  private static putCachedUrl(cacheKey: string, url: string): void {
    if (OnlineSource.resolveCache.size >= OnlineSource.RESOLVE_CACHE_MAX) {
      for (const oldestKey of OnlineSource.resolveCache.keys()) {
        OnlineSource.resolveCache.delete(oldestKey);
        break;
      }
    }
    const entry = new ResolveCacheEntry();
    entry.url = url;
    entry.expireAtMs = Date.now() + OnlineSource.RESOLVE_CACHE_TTL_MS;
    OnlineSource.resolveCache.set(cacheKey, entry);
  }

  private static buildArtwork(albumMid: string): string {
    return `https://y.gtimg.cn/music_photo_new/T002R300x300M000${albumMid}.jpg`;
  }

  static async search(keyword: string): Promise<OnlineSearchResult> {
    const result = new OnlineSearchResult();
    const client = http.createHttp();
    try {
      const param: QqParamReq = {
        search_type: 0,
        query: keyword,
        page_num: 1,
        num_per_page: 30
      };
      const request: QqSearchRequest = {
        comm: { ct: 19, cv: 0 },
        req_1: {
          method: 'DoSearchForQQMusicDesktop',
          module: 'music.search.SearchCgiService',
          param: param
        }
      };
      const header: Record<string, string> = {
        'Content-Type': 'application/json',
        'Referer': 'https://y.qq.com/',
        'Origin': 'https://y.qq.com',
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
      };
      const resp = await client.request(OnlineSource.SEARCH_URL, {
        method: http.RequestMethod.POST,
        header: header,
        extraData: JSON.stringify(request),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 20000
      });
      if (resp.responseCode !== 200) {
        AppLog.warn(`online search http ${resp.responseCode}`);
        result.error = `搜索失败（HTTP ${resp.responseCode}）`;
        return result;
      }
      const text = typeof resp.result === 'string' ? resp.result : '';
      const parsed = JSON.parse(text) as QqSearchResp;
      const code = parsed.req_1?.code ?? -1;
      if (code !== 0) {
        AppLog.warn(`online search rejected, code ${code}`);
        if (code === 2001) {
          result.error = '搜索太频繁了，休息一下再试';
        } else {
          result.error = `搜索失败（错误码 ${code}）`;
        }
        return result;
      }
      const rawList = parsed.req_1?.data?.body?.song?.list;
      if (rawList === undefined) {
        AppLog.warn(`online search bad body, len ${text.length}`);
        result.error = '搜索失败，未获取到结果';
        return result;
      }
      for (const raw of rawList) {
        const mid = raw?.mid ?? '';
        const name = raw?.name ?? '';
        if (mid === '' || name === '') {
          continue;
        }
        const song = new OnlineSong();
        song.songMid = mid;
        song.title = name;
        song.albumMid = raw?.album?.mid ?? '';
        song.album = raw?.album?.name ?? '';
        song.durationMs = (raw?.interval ?? 0) * 1000;
        const singers = raw?.singer ?? [];
        const names: string[] = [];
        for (const singer of singers) {
          const singerName = singer?.name ?? '';
          if (singerName !== '') {
            names.push(singerName);
          }
        }
        song.artist = names.join(' / ');
        if (song.albumMid !== '') {
          song.artworkUrl = OnlineSource.buildArtwork(song.albumMid);
        }
        result.songs.push(song);
      }
      AppLog.info(`online search ok, ${result.songs.length} songs`);
      return result;
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`online search failed, code ${err.code}`);
      result.error = '网络请求失败，请检查网络连接';
      return result;
    } finally {
      client.destroy();
    }
  }

  static async resolvePlayUrl(apiUrl: string, apiKey: string, songMid: string,
    quality: string): Promise<OnlineUrlResult> {
    const result = new OnlineUrlResult();
    if (apiUrl.trim() === '') {
      result.error = '未配置音源地址';
      return result;
    }
    const cacheKey = `${apiUrl}|${songMid}|${quality}`;
    const cachedUrl = OnlineSource.getCachedUrl(cacheKey);
    if (cachedUrl !== '') {
      result.url = cachedUrl;
      AppLog.info('resolve url cached, skip request');
      return result;
    }
    const base = apiUrl.endsWith('/') ? apiUrl.substring(0, apiUrl.length - 1) : apiUrl;
    const fullUrl = `${base}/url/tx/${songMid}/${quality}`;
    const client = http.createHttp();
    try {
      const header: Record<string, string> = { 'X-Request-Key': apiKey };
      const resp = await client.request(fullUrl, {
        method: http.RequestMethod.GET,
        header: header,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 30000
      });
      if (resp.responseCode !== 200) {
        if (resp.responseCode === 429) {
          result.error = '音源服务器限流（429），请稍后再试或在设置中更换音源地址';
        } else if (resp.responseCode === 502 || resp.responseCode === 503) {
          result.error = '音源服务器暂时不可用，请稍后再试或在设置中更换音源地址';
        } else {
          result.error = `音源服务器无响应（HTTP ${resp.responseCode}）`;
        }
        AppLog.warn(`resolve url http ${resp.responseCode}`);
        return result;
      }
      const text = typeof resp.result === 'string' ? resp.result.trim() : '';
      if (text.startsWith('http://') || text.startsWith('https://')) {
        OnlineSource.putCachedUrl(cacheKey, text);
        result.url = text;
        return result;
      }
      const parsed = JSON.parse(text) as LxUrlResp;
      const code = parsed.code ?? -1;
      if (code !== 0) {
        result.error = OnlineSource.describeCode(code);
        return result;
      }
      const url = parsed.data ?? parsed.url ?? '';
      if (url === '') {
        result.error = '未返回播放链接，换首歌试试吧';
        return result;
      }
      OnlineSource.putCachedUrl(cacheKey, url);
      result.url = url;
      return result;
    } catch (error) {
      const err = error as BusinessError;
      AppLog.warn(`resolve url failed, code ${err.code}`);
      result.error = '解析播放链接失败，请检查网络或稍后再试';
      return result;
    } finally {
      client.destroy();
    }
  }

  private static describeCode(code: number): string {
    if (code === 1) {
      return 'IP 已被音源服务器暂时封锁，请稍后再试';
    }
    if (code === 2) {
      return '获取播放链接失败，换首歌试试吧';
    }
    if (code === 4) {
      return '音源服务器开小差了，请稍后再试';
    }
    if (code === 5) {
      return '音源服务器繁忙，请稍后再试';
    }
    if (code === 6) {
      return '请求参数有误，请检查音源设置';
    }
    return `获取播放链接失败（错误码 ${code}）`;
  }
}
