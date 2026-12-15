// pages/view/Facility.ets
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppTheme } from '../../tools/Theme';
import { WeatherService } from '../../tools/WeatherService';
import { prefUtil, PrefKeys } from '../../tools/PreferencesUtil';

/** 设备卡片数据模型 */
class DeviceCardItem {
  /** 唯一标识 */
  key: string;
  /** 设备图标 */
  icon: Resource;
  /** 设备名称 */
  title: string;
  /** 设备描述 */
  subtitle: string;
  /** 状态文案 */
  status: string;
  /** 状态色 */
  statusColor: ResourceColor;
  /** 跳转路由，空串表示不可跳转 */
  route: string;

  constructor(key: string, icon: Resource, title: string, subtitle: string, status: string,
    statusColor: ResourceColor, route: string) {
    this.key = key;
    this.icon = icon;
    this.title = title;
    this.subtitle = subtitle;
    this.status = status;
    this.statusColor = statusColor;
    this.route = route;
  }
}

@Entry  // 标记这个组件为应用的入口组件
@Component  // 标记这个结构体是一个自定义组件
export default struct Facility {  // 定义一个名为Facility的组件

  /** 已展开显示的卡片数量（用于入场动画错峰） */
  @State revealCount: number = 0;
  /** 当前处于按压态的卡片标识 */
  @State pressedKey: string = '';
  /** 顶部天气文案 */
  @State weatherText: string = '苏州 14°';
  /** 拖拽过程中跟随手指的卡片 */
  @State draggingItem: DeviceCardItem = new DeviceCardItem('none', $r('app.media.ic_lamp'), '', '', '',
    AppTheme.BRAND_BLUE, '');
  /** 设备列表（顺序可拖拽调整） */
  @State devices: DeviceCardItem[] = [
    new DeviceCardItem('light', $r('app.media.ic_lamp'), '灯光', '暂无灯光设备', '离线',
      AppTheme.STATUS_OFFLINE, 'pages/Light'),
    new DeviceCardItem('environment', $r('app.media.ic_leaf'), '环境', '暂无环境信息', '离线',
      AppTheme.STATUS_OFFLINE, 'pages/Environment'),
    new DeviceCardItem('monitor', $r('app.media.ic_camera'), '门锁监控', '查看门锁状态', '离线',
      AppTheme.STATUS_OFFLINE, 'pages/Monitor'),
    new DeviceCardItem('smoke', $r('app.media.ic_somkebell'), '烟雾报警', '设备数 1', '在线',
      AppTheme.STATUS_ONLINE, 'pages/Smokealarm'),
    new DeviceCardItem('projector', $r('app.media.ic_projector'), '客厅的小明 Q3 Pro', '未分配房间 | 长期离线', '离线',
      AppTheme.STATUS_OFFLINE, ''),
    new DeviceCardItem('add', $r('app.media.ic_add'), '添加设备', '配网 / 扫码 / 手动输入', '新建',
      AppTheme.BRAND_BLUE, 'pages/DevicePairing')
  ];

  aboutToAppear(): void {
    this.restoreOrder();
    this.refreshWeather();
    for (let i = 1; i <= this.devices.length; i++) {
      setTimeout(() => {
        this.revealCount = i;
      }, 60 * i);
    }
  }

  /** 刷新顶部天气（在线失败时自动回退到缓存） */
  private async refreshWeather(): Promise<void> {
    const snapshot = await WeatherService.fetch();
    this.weatherText = snapshot.displayText();
  }

  /** 恢复上次拖拽保存的设备顺序 */
  private async restoreOrder(): Promise<void> {
    const saved = await prefUtil.getString(PrefKeys.DEVICE_ORDER, '');
    if (saved.length === 0) {
      return;
    }
    let keys: string[] = [];
    try {
      keys = JSON.parse(saved) as string[];
    } catch (error) {
      hilog.warn(0x0000, 'Facility', '设备排序缓存解析失败，使用默认顺序');
      return;
    }
    const sorted: DeviceCardItem[] = [];
    for (const key of keys) {
      const found = this.devices.find((item: DeviceCardItem) => item.key === key);
      if (found !== undefined) {
        sorted.push(found);
      }
    }
    for (const item of this.devices) {
      if (!keys.includes(item.key)) {
        sorted.push(item);
      }
    }
    this.devices = sorted;
  }

  /** 保存当前设备顺序 */
  private async saveOrder(): Promise<void> {
    const keys: string[] = this.devices.map((item: DeviceCardItem) => item.key);
    await prefUtil.setString(PrefKeys.DEVICE_ORDER, JSON.stringify(keys));
  }

  /** 把 itemIndex 处的卡片移动到 insertIndex */
  private moveItem(itemIndex: number, insertIndex: number): void {
    if (itemIndex === insertIndex || itemIndex < 0 || insertIndex < 0) {
      return;
    }
    if (itemIndex >= this.devices.length || insertIndex > this.devices.length) {
      return;
    }
    const list: DeviceCardItem[] = this.devices.slice();
    const moved: DeviceCardItem = list[itemIndex];
    list.splice(itemIndex, 1);
    list.splice(insertIndex, 0, moved);
    this.devices = list;
  }

  /** 拖拽落位：交换数组位置并保存排序 */
  private handleItemDrop(event: ItemDragInfo, itemIndex: number, insertIndex: number,
    isSuccess: boolean): void {
    if (!isSuccess || insertIndex >= this.devices.length) {
      return;
    }
    this.moveItem(itemIndex, insertIndex);
    this.saveOrder();
  }

  /** 拖拽过程中跟随手指的预览卡片 */
  @Builder
  dragPreviewCard() {
    Column() {
      Row() {
        Image(this.draggingItem.icon)
          .width(30)
          .height(30)
          .fillColor(AppTheme.BRAND_BLUE)
          .draggable(false)
      }
      .width(52)
      .height(52)
      .borderRadius(AppTheme.RADIUS_MD)
      .backgroundColor(AppTheme.ICON_TILE_BG)
      .justifyContent(FlexAlign.Center)

      Text(this.draggingItem.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppTheme.TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 8 })
    }
    .width(124)
    .padding(12)
    .borderRadius(AppTheme.RADIUS_LG)
    .backgroundColor(AppTheme.CARD_BG)
    .shadow(AppTheme.FLOATING_SHADOW)
  }

  /** 卡片入场透明度 */
  private cardOpacity(index: number): number {
    return index < this.revealCount ? 1 : 0;
  }

  /** 卡片入场位移 */
  private cardOffset(index: number): number {
    return index < this.revealCount ? 0 : 18;
  }

  /** 统一的路由跳转 */
  private pushPage(route: string): void {
    this.getUIContext().getRouter().pushUrl({
      url: route
    }).catch((err: BusinessError) => {
      hilog.error(0x0000, 'Facility', '跳转失败: %{public}s', route);
    });
  }

  /** 按压反馈处理 */
  private handleTouch(key: string, event: TouchEvent): void {
    if (event.type === TouchType.Down) {
      this.pressedKey = key;
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.pressedKey = '';
    }
  }

  /** 设备卡片 */
  @Builder
  deviceCard(item: DeviceCardItem, index: number) {
    Column() {
      Column() {
        Row() {
          Row() {
            Image(item.icon)
              .width(26)
              .height(26)
              .fillColor(AppTheme.BRAND_BLUE)
              .draggable(false)
          }
          .width(46)
          .height(46)
          .borderRadius(AppTheme.RADIUS_MD)
          .backgroundColor(AppTheme.ICON_TILE_BG)
          .justifyContent(FlexAlign.Center)

          Blank()

          Row() {
            Row()
              .width(6)
              .height(6)
              .borderRadius(3)
              .backgroundColor(item.statusColor)
              .margin({ right: 5 })
            Text(item.status)
              .fontSize(10)
              .fontColor(AppTheme.TEXT_SECONDARY)
          }
          .padding({ left: 7, right: 9, top: 4, bottom: 4 })
          .borderRadius(AppTheme.RADIUS_PILL)
          .backgroundColor(AppTheme.CARD_BG_ALT)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(item.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppTheme.TEXT_PRIMARY)
          .margin({ top: AppTheme.SPACE_MD })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(item.subtitle)
          .fontSize(12)
          .fontColor(AppTheme.TEXT_TERTIARY)
          .margin({ top: AppTheme.SPACE_XS })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(14)
      .borderRadius(AppTheme.RADIUS_LG)
      .backgroundColor(AppTheme.CARD_BG)
      .shadow(AppTheme.CARD_SHADOW)
    }
    .width('100%')
    .scale({ x: this.pressedKey === item.key ? 0.96 : 1, y: this.pressedKey === item.key ? 0.96 : 1 })
    .opacity(this.cardOpacity(index))
    .translate({ y: this.cardOffset(index) })
    .animation({ duration: 220, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      this.handleTouch(item.key, event);
    })
    .onClick(() => {
      if (item.route.length > 0) {
        this.pushPage(item.route);
      }
    })
  }

  /** 房间筛选胶囊 */
  @Builder
  roomChip(label: string, active: boolean) {
    Text(label)
      .fontSize(13)
      .fontWeight(active ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(active ? AppTheme.ON_BRAND : AppTheme.ON_BRAND_MUTED)
      .padding({ left: 14, right: 14, top: 7, bottom: 7 })
      .borderRadius(AppTheme.RADIUS_PILL)
      .backgroundColor(active ? '#40FFFFFF' : '#1FFFFFFF')
  }

  /** 概览统计胶囊 */
  @Builder
  statChip(value: string, label: string, dotColor: ResourceColor) {
    Row() {
      Row()
        .width(8)
        .height(8)
        .borderRadius(4)
        .backgroundColor(dotColor)
        .margin({ right: 6 })
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT_PRIMARY)
      Text(label)
        .fontSize(12)
        .fontColor(AppTheme.TEXT_SECONDARY)
        .margin({ left: 4 })
    }
    .padding({ left: 12, right: 14, top: 8, bottom: 8 })
    .borderRadius(AppTheme.RADIUS_PILL)
    .backgroundColor(AppTheme.CARD_BG)
    .shadow(AppTheme.CARD_SHADOW)
  }

  /** 渐变头部 */
  @Builder
  header() {
    Column() {
      Row() {
        Column() {
          Text('全屋')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ON_BRAND)
          Text('欢迎回家，小猫')
            .fontSize(13)
            .fontColor(AppTheme.ON_BRAND_MUTED)
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Image($r('app.media.ic_cloudy'))
            .width(16)
            .height(16)
            .fillColor(AppTheme.ON_BRAND)
            .margin({ right: 6 })
          Text(this.weatherText)
            .fontSize(13)
            .fontColor(AppTheme.ON_BRAND)
        }
        .padding({ left: 12, right: 14, top: 8, bottom: 8 })
        .borderRadius(AppTheme.RADIUS_PILL)
        .backgroundColor('#33FFFFFF')
        .onClick(() => {
          this.refreshWeather();
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 8 }) {
        this.roomChip('全屋', true)
        this.roomChip('卧室', false)
        this.roomChip('客厅', false)
        this.roomChip('厨房', false)
      }
      .width('100%')
      .margin({ top: 18 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 20, right: 20, top: 22, bottom: 22 })
    .linearGradient(AppTheme.BRAND_GRADIENT)
    .borderRadius({ bottomLeft: AppTheme.RADIUS_XL, bottomRight: AppTheme.RADIUS_XL })
  }

  // 组件的build方法，定义UI结构
  build() {
    Column() {  // 创建一个列布局作为主容器
      this.header()

      // 设备概览
      Row({ space: 10 }) {
        this.statChip('1', '在线', AppTheme.STATUS_ONLINE)
        this.statChip('4', '离线', AppTheme.STATUS_OFFLINE)
        this.statChip('0', '告警', AppTheme.STATUS_ERROR)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 4 })

      // 主内容滚动区
      Scroll() {
        Column() {
          Row() {
            Text('我的设备')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppTheme.TEXT_PRIMARY)
            Blank()
            Text('长按可拖动排序')
              .fontSize(11)
              .fontColor(AppTheme.TEXT_TERTIARY)
          }
          .width('100%')
          .margin({ bottom: 12 })

          Grid() {  // 创建一个网格布局
            ForEach(this.devices, (item: DeviceCardItem, index: number) => {
              GridItem() {
                this.deviceCard(item, index)
              }
            }, (item: DeviceCardItem) => item.key)
          }
          .columnsTemplate('1fr 1fr')
          .rowsGap(12)
          .columnsGap(12)
          .width('100%')
          .editMode(true)
          .supportAnimation(true)
          .onItemDragStart((event: ItemDragInfo, itemIndex: number) => {
            if (itemIndex >= 0 && itemIndex < this.devices.length) {
              this.draggingItem = this.devices[itemIndex];
            }
            return this.dragPreviewCard();
          })
          .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number,
            isSuccess: boolean) => {
            this.handleItemDrop(event, itemIndex, insertIndex, isSuccess);
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')  // 设置列宽度为100%
    .height('100%')  // 设置列高度为100%
    .backgroundColor(AppTheme.PAGE_BG)  // 统一页面背景
  }
}
