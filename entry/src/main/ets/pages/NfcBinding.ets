// NfcBinding.ets — NFC 门禁绑定页（Phase 3.4）
// 对接 Esp32BleService BLE 配网流程：扫描 → 连接 → 写入 WiFi 凭据 → 发起配网
// 绑定成功后写入已配对设备列表（Preferences）
import { hilog } from '@kit.PerformanceAnalysisKit';
import { esp32BleService, BtDevice } from '../tools/Bluetooth';
import { ensureBluetoothPermission } from '../tools/PermissionHelper';
import { addPairedDevice, PairedDevice } from '../tools/AppModels';
import { AppTheme } from '../tools/Theme';

const TAG = 'NfcBinding';
const BLE_SCAN_DURATION_MS = 12000;

@Entry
@Component
struct NfcBinding {
  @State bleDevices: BtDevice[] = [];
  @State isScanning: boolean = false;
  @State connectedDeviceId: string = '';
  @State statusLog: string = '等待操作...';
  @State ssidInput: string = '';
  @State passwordInput: string = '';
  @State isSending: boolean = false;
  private bleDeviceMap: Map<string, BtDevice> = new Map();

  aboutToAppear(): void {
    esp32BleService.setOnDeviceFound((device: BtDevice) => {
      if (!this.bleDeviceMap.has(device.deviceId)) {
        this.bleDeviceMap.set(device.deviceId, device);
        this.bleDevices.push(device);
      }
    });
    esp32BleService.setOnProvisionStatus((status: string, message: string) => {
      this.appendLog('[' + status + '] ' + message);
      if (status === 'connected') {
        this.connectedDeviceId = esp32BleService.getCurrentDeviceId();
      } else if (status === 'disconnected') {
        this.connectedDeviceId = '';
      }
    });
  }

  aboutToDisappear(): void {
    if (this.isScanning) {
      esp32BleService.stopScan();
    }
  }

  private appendLog(message: string): void {
    this.statusLog = message + '\n' + this.statusLog;
  }

  // ==================== 扫描与连接 ====================

  private async startScan(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      this.appendLog('[error] 获取上下文失败');
      return;
    }
    const granted = await ensureBluetoothPermission(context);
    if (!granted) {
      this.appendLog('[error] 未授予蓝牙权限');
      return;
    }
    const enabled = await esp32BleService.enableBluetooth();
    if (!enabled) {
      this.appendLog('[error] 蓝牙开启失败，请检查系统蓝牙开关');
      return;
    }
    this.bleDevices = [];
    this.bleDeviceMap.clear();
    this.isScanning = true;
    this.appendLog('[scan] 正在扫描 ESP32 配网设备...');
    esp32BleService.startScan(BLE_SCAN_DURATION_MS);
    setTimeout(() => {
      this.isScanning = false;
      this.appendLog('[scan] 扫描结束，发现 ' + this.bleDevices.length + ' 个设备');
    }, BLE_SCAN_DURATION_MS);
  }

  private async connectDevice(device: BtDevice): Promise<void> {
    this.appendLog('[connect] 正在连接 ' + device.deviceName + ' ...');
    const ok = await esp32BleService.connectDevice(device.deviceId);
    if (!ok) {
      this.appendLog('[error] 连接失败，请靠近设备后重试');
    }
  }

  // ==================== 配网 ====================

  private async sendProvision(): Promise<void> {
    if (!this.ssidInput || !this.passwordInput) {
      this.appendLog('[error] 请输入 WiFi 名称和密码');
      return;
    }
    this.isSending = true;
    const ok = await esp32BleService.sendProvisionInfo({
      ssid: this.ssidInput,
      password: this.passwordInput,
    });
    if (!ok) {
      this.appendLog('[error] WiFi 凭据写入失败');
      this.isSending = false;
      return;
    }
    const started = await esp32BleService.startProvisioning();
    if (!started) {
      this.appendLog('[error] 配网指令发送失败');
      this.isSending = false;
      return;
    }
    // 绑定成功，写入已配对设备
    const device = new PairedDevice();
    device.deviceId = esp32BleService.getCurrentDeviceId();
    device.name = 'NFC门禁';
    device.source = 'ble';
    device.boundAt = Date.now();
    await addPairedDevice(device);
    this.appendLog('[done] 配网指令已发送，设备将接入 WiFi 并绑定');
    this.getUIContext().getPromptAction().showToast({ message: '配网指令已发送' });
    this.isSending = false;
  }

  // ==================== UI ====================

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })

        Text('NFC 门禁绑定')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(24)
      }
      .width('100%')
      .padding(16)

      Scroll() {
        Column() {
          // 步骤说明
          Column() {
            Row() {
              Image($r('app.media.ic_nfc'))
                .width(28)
                .height(28)
                .margin({ right: 10 })

              Text('绑定流程')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
            }
            .width('100%')

            Text('1. 点击「扫描设备」搜索附近的 ESP32 配网蓝牙信号\n' +
              '2. 点击目标设备完成 BLE 连接\n' +
              '3. 输入家庭 WiFi 名称与密码\n' +
              '4. 点击「发送配网信息」，设备接入网络后即可远程控制')
              .fontSize(13)
              .fontColor($r('app.color.graphite_grey'))
              .margin({ top: 10 })
              .width('100%')
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')

          // 设备扫描与连接
          Column() {
            Row() {
              Text('附近设备')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT_PRIMARY)
                .layoutWeight(1)

              if (this.isScanning) {
                LoadingProgress()
                  .width(20)
                  .height(20)
                  .margin({ right: 8 })

                Text('扫描中...')
                  .fontSize(13)
                  .fontColor($r('app.color.graphite_grey'))
              } else {
                Button('扫描设备')
                  .fontSize(13)
                  .height(32)
                  .backgroundColor(AppTheme.BRAND_GREEN)
                  .onClick(() => {
                    this.startScan();
                  })
              }
            }
            .width('100%')

            if (this.connectedDeviceId) {
              Text('已连接: ' + this.connectedDeviceId)
                .fontSize(13)
                .fontColor($r('app.color.forest_green'))
                .margin({ top: 8 })
                .width('100%')
            }

            ForEach(this.bleDevices, (item: BtDevice) => {
              Row() {
                Column() {
                  Text(item.deviceName)
                    .fontSize(15)
                    .fontColor(AppTheme.TEXT_PRIMARY)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('信号强度: ' + item.rssi + ' dBm')
                    .fontSize(12)
                    .fontColor($r('app.color.graphite_grey'))
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                if (this.connectedDeviceId === item.deviceId) {
                  Text('已连接')
                    .fontSize(13)
                    .fontColor($r('app.color.forest_green'))
                } else {
                  Button('连接')
                    .fontSize(13)
                    .height(30)
                    .backgroundColor(AppTheme.BRAND_GREEN)
                    .onClick(() => {
                      this.connectDevice(item);
                    })
                }
              }
              .width('100%')
              .padding(12)
              .backgroundColor(AppTheme.PAGE_BG)
              .borderRadius(8)
              .margin({ top: 8 })
            }, (item: BtDevice) => item.deviceId)
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')
          .margin({ top: 16 })

          // WiFi 配网信息
          Column() {
            Text('WiFi 配网信息')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.TEXT_PRIMARY)
              .width('100%')

            TextInput({ placeholder: 'WiFi 名称 (SSID)' })
              .height(40)
              .fontSize(14)
              .margin({ top: 12 })
              .onChange((value: string) => {
                this.ssidInput = value;
              })

            TextInput({ placeholder: 'WiFi 密码' })
              .height(40)
              .fontSize(14)
              .margin({ top: 10 })
              .type(InputType.Password)
              .onChange((value: string) => {
                this.passwordInput = value;
              })

            Button('发送配网信息')
              .width('100%')
              .height(40)
              .fontSize(14)
              .margin({ top: 14 })
              .backgroundColor(AppTheme.BRAND_GREEN)
              .enabled(this.connectedDeviceId !== '' && !this.isSending)
              .onClick(() => {
                this.sendProvision();
              })

            if (!this.connectedDeviceId) {
              Text('请先连接目标设备')
                .fontSize(12)
                .fontColor($r('app.color.graphite_grey'))
                .margin({ top: 6 })
            }
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')
          .margin({ top: 16 })

          // 状态日志
          Column() {
            Text('配网状态')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.TEXT_PRIMARY)
              .width('100%')

            Text(this.statusLog)
              .fontSize(12)
              .fontColor($r('app.color.graphite_grey'))
              .margin({ top: 8 })
              .width('100%')
              .height(120)
              .textAlign(TextAlign.Start)
          }
          .padding(16)
          .backgroundColor(AppTheme.CARD_BG)
          .borderRadius(AppTheme.RADIUS_LG)
          .width('100%')
          .margin({ top: 16, bottom: 30 })
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.PAGE_BG)
  }
}
