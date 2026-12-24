import { PlayMode } from './PlayModels';

export class AppSettings {
  playMode: PlayMode = PlayMode.REPEAT_ALL;
  volume: number = 1.0;
  theme: string = 'light';
  lyricEnabled: boolean = true;
  lyricOffsetMs: number = 0;
  onlineEnabled: boolean = false;
  onlineQuality: string = '128k';
  onlineApiUrl: string = '';
  onlineApiKey: string = '';
}
