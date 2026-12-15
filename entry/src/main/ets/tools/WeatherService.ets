/**
 * 天气服务（顶部天气区）
 *
 * 使用 HMS WeatherServiceKit（@kit.WeatherServiceKit，API 12+）拉取实时天气。
 * 该能力依赖 AppGallery Connect 应用配置，未配置或无网络时自动回退到本地缓存，
 * 保证界面始终有可用的兜底数据，不会因外部服务异常导致白屏或崩溃。
 */
import { weatherService } from '@kit.WeatherServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { prefUtil, PrefKeys } from './PreferencesUtil';

const DOMAIN = 0x0000;

/** 默认城市（苏州） */
const DEFAULT_CITY: string = '苏州';
/** 默认城市纬度 */
const DEFAULT_LATITUDE: number = 31.30;
/** 默认城市经度 */
const DEFAULT_LONGITUDE: number = 120.62;

/** 天气快照 */
export class WeatherSnapshot {
  /** 城市名 */
  city: string;
  /** 温度（摄氏度） */
  temperature: number;
  /** 相对湿度（%） */
  humidity: number;
  /** 数据来源：'live' 在线数据 / 'cache' 本地缓存 / 'default' 默认值 */
  source: string;

  constructor(city: string, temperature: number, humidity: number, source: string) {
    this.city = city;
    this.temperature = temperature;
    this.humidity = humidity;
    this.source = source;
  }

  /** 展示文案，如「苏州 24°」 */
  displayText(): string {
    return `${this.city} ${Math.round(this.temperature)}°`;
  }
}

/** 天气服务 */
export class WeatherService {
  /**
   * 拉取实时天气
   * @param city 城市名称（默认苏州）
   * @returns 天气快照，失败时返回缓存或默认值
   */
  static async fetch(city: string = DEFAULT_CITY): Promise<WeatherSnapshot> {
    try {
      const location: weatherService.Location = {
        latitude: DEFAULT_LATITUDE,
        longitude: DEFAULT_LONGITUDE
      };
      const request: weatherService.WeatherRequest = {
        location: location
      };
      const weather: weatherService.Weather = await weatherService.getWeather(request);
      const current: weatherService.CurrentWeather | undefined = weather.current;
      if (current === undefined) {
        hilog.warn(DOMAIN, 'WeatherService', '天气服务未返回实时数据，使用缓存');
        return WeatherService.readCache(city);
      }
      const snapshot = new WeatherSnapshot(city, current.temperature, current.humidity, 'live');
      await WeatherService.writeCache(snapshot);
      return snapshot;
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, 'WeatherService', '天气服务不可用: %{public}s', err.message);
      return WeatherService.readCache(city);
    }
  }

  /** 读取本地缓存，无缓存时返回默认值 */
  private static async readCache(city: string): Promise<WeatherSnapshot> {
    const temp = await prefUtil.getNumber(PrefKeys.WEATHER_TEMP, 0);
    const humidity = await prefUtil.getNumber(PrefKeys.WEATHER_HUMIDITY, 0);
    const cachedCity = await prefUtil.getString(PrefKeys.WEATHER_CITY, city);
    if (temp === 0) {
      return new WeatherSnapshot(city, 14, 60, 'default');
    }
    return new WeatherSnapshot(cachedCity, temp, humidity, 'cache');
  }

  /** 写入本地缓存 */
  private static async writeCache(snapshot: WeatherSnapshot): Promise<void> {
    await prefUtil.setString(PrefKeys.WEATHER_CITY, snapshot.city);
    await prefUtil.setNumber(PrefKeys.WEATHER_TEMP, snapshot.temperature);
    await prefUtil.setNumber(PrefKeys.WEATHER_HUMIDITY, snapshot.humidity);
  }
}
