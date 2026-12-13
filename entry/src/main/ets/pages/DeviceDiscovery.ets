// DeviceDiscovery.ets — 设备发现扫描页（Phase 3.1）
// 双通道扫描：UDP 局域网广播发现 + BLE 蓝牙扫描
// LAN 设备一键绑定（Preferences 持久化），BLE 设备跳转配网流程
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { server, IoTDeviceData } from '../tools/server';
import { esp32BleService, BtDevice } from '../tools/Bluetooth';
import { ensureBluetoothPermission } from '../tools/PermissionHelper';
import { addPairedDevice, PairedDevice } from '../tools/AppModels';

const TAG = 'DeviceDiscovery';
const UDP_DISCOVER_MESSAGE = 'DISCOVER_IOT';
const BLE_SCAN_DURATION_MS = 12000;

@Entry
@Component
struct DeviceDiscovery {
  @State udpDevices: IoTDeviceData[] = [];
  @State bleDevices: BtDevice[] = [];
  @State isUdpScanning: boolean = false;
  @State isBleScanning: boolean = false;
  @State bleStatusText: string = '';
  private bleDeviceMap: Map<string, BtDevice> = new Map();

  aboutToAppear(): void {
    server.setOnDeviceFound((deviceData: IoTDeviceData) => {
      this.addUdpDevice(deviceData);
    });
    esp32BleService.setOnDeviceFound((device: BtDevice) => {
      this.addBleDevice(device);
    });
  }

  aboutToDisappear(): void {
    this.stopUdpScan();
    this.stopBleScan();
    server.setOnDeviceFound(null);
  }

  // ==================== UDP 发现 ====================

  private addUdpDevice(deviceData: IoTDeviceData): void {
    for (const item of this.udpDevices) {
      if (item.deviceName === deviceData.deviceName) {
        return; // 去重
      }
    }
    this.udpDevices.push(deviceData);
  }

  private startUdpScan(): void {
    this.udpDevices = [];
    const ok = server.startUdpDiscovery();
    if (!ok) {
      this.bleStatusText = '';
      return;
    }
    server.sendUdpBroadcast(UDP_DISCOVER_MESSAGE);
    this.isUdpScanning = true;
    hilog.info(0x0000, TAG, 'UDP 设备发现已启动');
  }

  private stopUdpScan(): void {
    if (this.isUdpScanning) {
      server.stopUdpDiscovery();
    }
    this.isUdpScanning = false;
  }

  private async bindUdpDevice(deviceData: IoTDeviceData): Promise<void> {
    const device = new PairedDevice();
    device.deviceId = deviceData.deviceName;
    device.name = deviceData.deviceName;
    device.source = 'udp';
    device.boundAt = Date.now();
    const added = await addPairedDevice(device);
    const message = added ? '已绑定: ' + device.name : '该设备已绑定过';
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  // ==================== BLE 扫描 ====================

  private addBleDevice(device: BtDevice): void {
    if (!this.bleDeviceMap.has(device.deviceId)) {
      this.bleDeviceMap.set(device.deviceId, device);
      this.bleDevices.push(device);
    }
  }

  private async startBleScan(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      this.bleStatusText = '获取上下文失败，无法扫描';
      return;
    }
    const granted = await ensureBluetoothPermission(context);
    if (!granted) {
      this.bleStatusText = '未授予蓝牙权限，无法扫描';
      return;
    }
    const enabled = await esp32BleService.enableBluetooth();
    if (!enabled) {
      this.bleStatusText = '蓝牙开启失败，请检查系统蓝牙开关';
      return;
    }
    this.bleDevices = [];
    this.bleDeviceMap.clear();
    this.bleStatusText = '正在扫描 BLE 设备...';
    this.isBleScanning = true;
    esp32BleService.startScan(BLE_SCAN_DURATION_MS);
    setTimeout(() => {
      this.isBleScanning = false;
      this.bleStatusText = this.bleDevices.length > 0
        ? '扫描结束，发现 ' + this.bleDevices.length + ' 个设备'
        : '扫描结束，未发现 BLE 设备';
    }, BLE_SCAN_DURATION_MS);
  }

  private stopBleScan(): void {
    if (this.isBleScanning) {
      esp32BleService.stopScan();
    }
    this.isBleScanning = false;
  }

  /** BLE 设备点击 → 跳转配网流程 */
  private gotoProvision(): void {
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/NfcBinding'
    }).catch((err: BusinessError) => {
      hilog.error(0x0000, TAG, '跳转配网页失败: %{public}s', JSON.stringify(err));
    });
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

        Text('设备发现')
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
          // UDP 局域网发现
          Column() {
            Row() {
              Text('局域网设备发现 (UDP)')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.jet_black'))
                .layoutWeight(1)

              if (this.isUdpScanning) {
                Button('停止')
                  .fontSize(13)
                  .height(32)
                  .backgroundColor($r('app.color.graphite_grey'))
                  .onClick(() => {
                    this.stopUdpScan();
                  })
              } else {
                Button('开始发现')
                  .fontSize(13)
                  .height(32)
                  .backgroundColor($r('app.color.forest_green'))
                  .onClick(() => {
                    this.startUdpScan();
                  })
              }
            }
            .width('100%')

            if (this.udpDevices.length === 0) {
              Text('点击「开始发现」向局域网广播，待添加设备将出现在此处')
                .fontSize(13)
                .fontColor($r('app.color.graphite_grey'))
                .margin({ top: 10 })
            }

            ForEach(this.udpDevices, (item: IoTDeviceData) => {
              Row() {
                Image($r('app.media.ic_gateway_online'))
                  .width(24)
                  .height(24)
                  .margin({ right: 12 })

                Column() {
                  Text(item.deviceName)
                    .fontSize(15)
                    .fontColor($r('app.color.jet_black'))
                  Text('数据字段 ' + item.data.length + ' 个')
                    .fontSize(12)
                    .fontColor($r('app.color.graphite_grey'))
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button('绑定')
                  .fontSize(13)
                  .height(30)
                  .backgroundColor($r('app.color.forest_green'))
                  .onClick(() => {
                    this.bindUdpDevice(item);
                  })
              }
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.olive_green'))
              .borderRadius(8)
              .margin({ top: 8 })
            }, (item: IoTDeviceData) => item.deviceName + item.timestamp.toString())
          }
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .width('100%')

          // BLE 蓝牙扫描
          Column() {
            Row() {
              Text('蓝牙设备扫描 (BLE)')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.jet_black'))
                .layoutWeight(1)

              if (this.isBleScanning) {
                Button('停止')
                  .fontSize(13)
                  .height(32)
                  .backgroundColor($r('app.color.graphite_grey'))
                  .onClick(() => {
                    this.stopBleScan();
                  })
              } else {
                Button('开始扫描')
                  .fontSize(13)
                  .height(32)
                  .backgroundColor($r('app.color.forest_green'))
                  .onClick(() => {
                    this.startBleScan();
                  })
              }
            }
            .width('100%')

            if (this.bleStatusText) {
              Text(this.bleStatusText)
                .fontSize(13)
                .fontColor($r('app.color.graphite_grey'))
                .margin({ top: 8 })
                .width('100%')
            }

            ForEach(this.bleDevices, (item: BtDevice) => {
              Row() {
                Image($r('app.media.ic_link'))
                  .width(24)
                  .height(24)
                  .margin({ right: 12 })

                Column() {
                  Text(item.deviceName)
                    .fontSize(15)
                    .fontColor($r('app.color.jet_black'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text('信号强度: ' + item.rssi + ' dBm')
                    .fontSize(12)
                    .fontColor($r('app.color.graphite_grey'))
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Button('去配网')
                  .fontSize(13)
                  .height(30)
                  .backgroundColor($r('app.color.forest_green'))
                  .onClick(() => {
                    this.gotoProvision();
                  })
              }
              .width('100%')
              .padding(12)
              .backgroundColor($r('app.color.olive_green'))
              .borderRadius(8)
              .margin({ top: 8 })
              .onClick(() => {
                this.gotoProvision();
              })
            }, (item: BtDevice) => item.deviceId)
          }
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .width('100%')
          .margin({ top: 16 })
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.olive_green'))
  }
}
