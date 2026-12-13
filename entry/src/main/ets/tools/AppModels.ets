/**
 * Phase3 应用数据模型：已配对设备、场景自动化规则 + 持久化存取 + 场景规则引擎
 * 数据通过 PreferencesUtil 持久化（PrefKeys.PAIRED_DEVICES / SCENE_CONFIGS）
 */
import { prefUtil, PrefKeys } from './PreferencesUtil';
import { Server } from './server';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'AppModels';

// ==================== 已配对设备 ====================

/** 已配对/绑定的设备 */
export class PairedDevice {
  deviceId: string = '';
  name: string = '';
  /** TCP 地址（手动输入/UDP 发现时可填） */
  address: string = '';
  port: number = 0;
  /** 绑定来源: 'ble' | 'udp' | 'manual' | 'paircode' */
  source: string = '';
  boundAt: number = 0;
}

/** 读取已配对设备列表 */
export async function loadPairedDevices(): Promise<PairedDevice[]> {
  const raw = await prefUtil.getString(PrefKeys.PAIRED_DEVICES, '');
  if (!raw) {
    return [];
  }
  try {
    return JSON.parse(raw) as PairedDevice[];
  } catch (error) {
    hilog.error(0x0000, TAG, '配对设备解析失败: %{public}s', JSON.stringify(error));
    return [];
  }
}

/** 保存已配对设备列表 */
async function savePairedDevices(devices: PairedDevice[]): Promise<void> {
  await prefUtil.setString(PrefKeys.PAIRED_DEVICES, JSON.stringify(devices));
}

/** 新增配对设备（按 deviceId 去重），返回是否新增成功 */
export async function addPairedDevice(device: PairedDevice): Promise<boolean> {
  const devices = await loadPairedDevices();
  for (const item of devices) {
    if (item.deviceId === device.deviceId) {
      return false;
    }
  }
  devices.push(device);
  await savePairedDevices(devices);
  return true;
}

/** 移除配对设备 */
export async function removePairedDevice(deviceId: string): Promise<void> {
  const devices = await loadPairedDevices();
  const remain: PairedDevice[] = [];
  for (const item of devices) {
    if (item.deviceId !== deviceId) {
      remain.push(item);
    }
  }
  await savePairedDevices(remain);
}

// ==================== 场景自动化规则 ====================

/** 条件类型 */
export class SceneCondType {
  static readonly TEMP_ABOVE: string = 'temp_above';
  static readonly TEMP_BELOW: string = 'temp_below';
  static readonly HUMI_ABOVE: string = 'humi_above';
  static readonly HUMI_BELOW: string = 'humi_below';
}

/** 动作类型 */
export class SceneActionType {
  static readonly LIGHT_ON: string = 'light_on';
  static readonly LIGHT_OFF: string = 'light_off';
  static readonly SEND: string = 'send';
}

/** 场景自动化规则 */
export class SceneRule {
  id: number = 0;
  name: string = '';
  /** 条件类型，见 SceneCondType */
  condType: string = SceneCondType.TEMP_ABOVE;
  /** 条件阈值（温度°C / 湿度%） */
  condValue: number = 30;
  /** 动作类型，见 SceneActionType */
  actionType: string = SceneActionType.LIGHT_OFF;
  /** 自定义指令内容（actionType === 'send' 时使用） */
  actionValue: string = '';
  enabled: boolean = true;
}

/** 读取场景规则列表 */
export async function loadSceneRules(): Promise<SceneRule[]> {
  const raw = await prefUtil.getString(PrefKeys.SCENE_CONFIGS, '');
  if (!raw) {
    return [];
  }
  try {
    return JSON.parse(raw) as SceneRule[];
  } catch (error) {
    hilog.error(0x0000, TAG, '场景规则解析失败: %{public}s', JSON.stringify(error));
    return [];
  }
}

/** 保存场景规则列表 */
export async function saveSceneRules(rules: SceneRule[]): Promise<void> {
  await prefUtil.setString(PrefKeys.SCENE_CONFIGS, JSON.stringify(rules));
}

/** 生成新规则 ID */
export function nextSceneRuleId(rules: SceneRule[]): number {
  let maxId = 0;
  for (const rule of rules) {
    if (rule.id > maxId) {
      maxId = rule.id;
    }
  }
  return maxId + 1;
}

// ==================== 场景规则引擎 ====================

/** 规则触发冷却时间（同一规则 60s 内不重复触发） */
const TRIGGER_COOLDOWN_MS = 60000;
/** 已触发时间戳表（key: 规则 id） */
const lastTriggerMap: Record<string, number> = {};

/**
 * 场景规则引擎：根据当前温湿度评估所有启用的规则，触发动作指令
 * @param tcp 已连接的 TCP 服务实例（用于发送动作指令）
 * @param temperature 当前温度°C
 * @param humidity 当前湿度%
 */
export async function evaluateSceneRules(tcp: Server, temperature: number, humidity: number): Promise<void> {
  const rules = await loadSceneRules();
  for (const rule of rules) {
    if (!rule.enabled) {
      continue;
    }
    let matched = false;
    if (rule.condType === SceneCondType.TEMP_ABOVE) {
      matched = temperature > rule.condValue;
    } else if (rule.condType === SceneCondType.TEMP_BELOW) {
      matched = temperature < rule.condValue;
    } else if (rule.condType === SceneCondType.HUMI_ABOVE) {
      matched = humidity > rule.condValue;
    } else if (rule.condType === SceneCondType.HUMI_BELOW) {
      matched = humidity < rule.condValue;
    }

    if (!matched) {
      continue;
    }

    // 触发冷却检查
    const key = rule.id.toString();
    const last = lastTriggerMap[key] ?? 0;
    if (Date.now() - last < TRIGGER_COOLDOWN_MS) {
      continue;
    }
    lastTriggerMap[key] = Date.now();

    // 计算动作指令：灯开 → 亮度 100，灯关 → 亮度 0（与 Light 页亮度协议一致），自定义 → 原样发送
    let command = '';
    if (rule.actionType === SceneActionType.LIGHT_ON) {
      command = '100';
    } else if (rule.actionType === SceneActionType.LIGHT_OFF) {
      command = '0';
    } else if (rule.actionType === SceneActionType.SEND) {
      command = rule.actionValue;
    }
    if (command) {
      hilog.info(0x0000, TAG, '场景规则触发: %{public}s → 指令 %{public}s', rule.name, command);
      await tcp.sendData(command);
    }
  }
}
