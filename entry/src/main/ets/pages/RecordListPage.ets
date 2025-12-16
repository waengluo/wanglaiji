/**
 * 人情记录列表页面
 * 支持多维度筛选、排序和多种视图模式
 */

import { DataService } from '../service/DataService';
import { HumanRecord, Person, FilterCondition, SortConfig, ViewMode, EventType, RelationshipType, RecordType, EventTypeConfig, RelationshipConfig } from '../model/DataModels';
import { ThemeConstants } from '../common/ThemeConstants';
import { router } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
// import { Blank } from '@ohos.arkui.advanced';

@Entry
@Component
struct RecordListPage {
  @State records: HumanRecord[] = [];
  @State persons: Person[] = [];
  @State loading: boolean = true;
  @State viewMode: ViewMode = ViewMode.LIST;
  @State showFilter: boolean = false;
  @State showSort: boolean = false;
  @State searchKeyword: string = '';
  @State filterCondition: FilterCondition = {};
  @State sortConfig: SortConfig = { field: 'createTime', order: 'desc' };
  @State selectedRecords: string[] = [];
  @State isSelectionMode: boolean = false;

  private dataService: DataService = DataService.getInstance();

  // 事件类型配置
  private eventTypeConfigs: EventTypeConfig[] = [
    { type: EventType.WEDDING, name: '婚礼', icon: '🎉', color: '#FF6B6B', isCustom: false },
    { type: EventType.FUNERAL, name: '丧礼', icon: '🕊️', color: '#4ECDC4', isCustom: false },
    { type: EventType.BIRTHDAY, name: '生日', icon: '🎂', color: '#45B7D1', isCustom: false },
    { type: EventType.FULL_MOON, name: '满月', icon: '👶', color: '#96CEB4', isCustom: false },
    { type: EventType.GRADUATION, name: '升学', icon: '🎓', color: '#FFEAA7', isCustom: false },
    { type: EventType.MOVING, name: '乔迁', icon: '🏠', color: '#DDA0DD', isCustom: false },
    { type: EventType.HOLIDAY, name: '节日', icon: '🎊', color: '#FFB347', isCustom: false },
    { type: EventType.VISIT_SICK, name: '探病', icon: '🏥', color: '#87CEEB', isCustom: false },
    { type: EventType.OTHER, name: '其他', icon: '📝', color: '#D3D3D3', isCustom: false }
  ];

  // 关系类型配置
  private relationshipConfigs: RelationshipConfig[] = [
    { type: RelationshipType.RELATIVE, name: '亲戚', icon: '👨‍👩‍👧‍👦', color: '#FF6B6B' },
    { type: RelationshipType.FRIEND, name: '朋友', icon: '👫', color: '#4ECDC4' },
    { type: RelationshipType.CLASSMATE, name: '同学', icon: '🎓', color: '#45B7D1' },
    { type: RelationshipType.COLLEAGUE, name: '同事', icon: '💼', color: '#96CEB4' },
    { type: RelationshipType.LEADER, name: '领导', icon: '👔', color: '#FFEAA7' },
    { type: RelationshipType.NEIGHBOR, name: '邻居', icon: '🏠', color: '#DDA0DD' },
    { type: RelationshipType.OTHER, name: '其他', icon: '👤', color: '#D3D3D3' }
  ];

  aboutToAppear() {
    this.loadData();
    this.setStatusBarColor();
  }

  onPageShow() {
    // 页面显示时刷新数据
    this.loadData();
    // 强制刷新主题缓存
    ThemeConstants.refreshTheme();
    // 重新设置状态栏颜色（主题可能已更改）
    this.setStatusBarColor();
  }

  /**
   * 设置状态栏颜色 - 使用动态主题颜色
   */
  private async setStatusBarColor() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const windowClass = await window.getLastWindow(context);
      if (windowClass) {
        windowClass.setWindowSystemBarProperties({
          statusBarContentColor: '#FFFFFF',
          statusBarColor: ThemeConstants.getPrimaryColor()
        });
      }
    } catch (error) {
      console.error('设置状态栏颜色失败:', JSON.stringify(error));
    }
  }

  /**
   * 加载数据
   */
  private async loadData() {
    try {
      this.loading = true;
      this.records = await this.dataService.getAllRecords(this.filterCondition, this.sortConfig);
      this.persons = await this.dataService.getAllPersons();
      this.loading = false;
    } catch (error) {
      console.error('加载数据失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  /**
   * 搜索记录
   */
  private async searchRecords() {
    this.filterCondition.keywords = this.searchKeyword.trim();
    await this.loadData();
  }

  /**
   * 切换视图模式
   */
  private switchViewMode(mode: ViewMode) {
    this.viewMode = mode;
  }

  /**
   * 应用筛选
   */
  private async applyFilter() {
    this.showFilter = false;
    await this.loadData();
  }

  /**
   * 应用排序
   */
  private async applySort() {
    this.showSort = false;
    await this.loadData();
  }

  /**
   * 重置筛选
   */
  private resetFilter() {
    this.filterCondition = {};
    this.searchKeyword = '';
    this.loadData();
  }

  /**
   * 删除记录
   */
  private async deleteRecord(record: HumanRecord) {
    try {
      await this.dataService.deleteRecord(record.id);
      await this.loadData();
    } catch (error) {
      console.error('删除记录失败:', JSON.stringify(error));
    }
  }

  /**
   * 批量删除记录
   */
  private async deleteSelectedRecords() {
    try {
      for (const recordId of this.selectedRecords) {
        await this.dataService.deleteRecord(recordId);
      }
      this.selectedRecords = [];
      this.isSelectionMode = false;
      await this.loadData();
    } catch (error) {
      console.error('批量删除记录失败:', JSON.stringify(error));
    }
  }

  /**
   * 切换选择模式
   */
  private toggleSelectionMode() {
    this.isSelectionMode = !this.isSelectionMode;
    if (!this.isSelectionMode) {
      this.selectedRecords = [];
    }
  }

  /**
   * 切换记录选择状态
   */
  private toggleRecordSelection(recordId: string) {
    const index = this.selectedRecords.indexOf(recordId);
    if (index > -1) {
      this.selectedRecords.splice(index, 1);
    } else {
      this.selectedRecords.push(recordId);
    }
  }

  /**
   * 获取人物信息
   */
  private getPersonInfo(personId: string): Person | null {
    return this.persons.find(p => p.id === personId) || null;
  }

  /**
   * 获取事件类型配置
   */
  private getEventTypeConfig(eventType: EventType) {
    return this.eventTypeConfigs.find(c => c.type === eventType) || this.eventTypeConfigs[8];
  }

  /**
   * 获取关系类型配置
   */
  private getRelationshipConfig(relationshipType: RelationshipType) {
    return this.relationshipConfigs.find(c => c.type === relationshipType) || this.relationshipConfigs[6];
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      // 搜索和筛选栏
      this.buildSearchBar()

      // 视图切换栏
      this.buildViewModeBar()

      // 内容区域
      if (this.loading) {
        this.buildLoadingView()
      } else if (this.records.length === 0) {
        this.buildEmptyView()
      } else {
        this.buildRecordList()
      }

      // 筛选面板
      if (this.showFilter) {
        this.buildFilterPanel()
      }

      // 排序面板
      if (this.showSort) {
        this.buildSortPanel()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  /**
   * 构建顶部导航栏 - 使用动态主题颜色
   */
  @Builder
  buildHeader() {
    Row() {
      Image($r('app.media.ic_back'))
        .width(24)
        .height(24)
        .fillColor('#FFFFFF')
        .onClick(() => {
          router.back();
        })

      Text('人情记录')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

      Row()
        .layoutWeight(1.0)  // 占据剩余空间

      Image($r('app.media.ic_add_01'))
        .width(24)
        .height(24)
        .margin({ left: 12 })
        .fillColor(Color.White)
        .onClick(() => {
          router.pushUrl({
            url: 'pages/AddRecordPage'
          });
        })
    }
    .width('100%')
    .height(60)
    .padding({ left: 20, right: 20 })
    .backgroundColor(ThemeConstants.getPrimaryColor())
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建搜索和筛选栏
   */
  @Builder
  buildSearchBar() {
    Row() {
      // Ant Design风格的搜索框
      Row() {
        Text('🔍')
          .fontSize(16)
          .fontColor('#8C8C8C')
          .margin({ right: 8 })
        
        TextInput({ placeholder: '搜索记录...' })
          .fontSize(14)
          .fontColor('#262626')
          .onChange((value: string) => {
            this.searchKeyword = value;
          })
          .onSubmit(() => {
            this.searchRecords();
          })
          .layoutWeight(1)
          .backgroundColor('transparent')
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .border({ width: 0 })
      }
      .layoutWeight(1)
      .height(40)
      .backgroundColor('#F5F5F5')
      .borderRadius(6)
      .padding({ left: 12, right: 12 })
      .border({
        width: 1,
        color: '#D9D9D9'
      })

      // Button('筛选')
      //   .fontSize(14)
      //   .fontColor('#1890FF')
      //   .backgroundColor('#F0F8FF')
      //   .borderRadius(6)
      //   .height(40)
      //   .padding({ left: 16, right: 16 })
      //   .margin({ left: 12 })
      //   .onClick(() => {
      //     this.showFilter = true;
      //   })

      Button('排序')
        .fontSize(14)
        .fontColor('#1890FF')
        .backgroundColor('#F0F8FF')
        .borderRadius(6)
        .height(40)
        .padding({ left: 16, right: 16 })
        .margin({ left: 8 })
        .onClick(() => {
          this.showSort = true;
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建视图切换栏
   */
  @Builder
  buildViewModeBar() {
    Row() {
      // 记录统计和操作按钮
      Row() {
        Text(`共${this.records.length}条记录`)
          .fontSize(14)
          .fontColor('#262626')
          .fontWeight(FontWeight.Medium)
        
        if (this.isSelectionMode) {
          Text(`已选择${this.selectedRecords.length}条`)
            .fontSize(12)
            .fontColor('#1890FF')
            .margin({ left: 8 })
        }
      }
      .layoutWeight(1)

      // 操作按钮
      Row() {
        if (this.isSelectionMode) {
          Button('取消')
            .fontSize(12)
            .fontColor('#8C8C8C')
            .backgroundColor('#F5F5F5')
            .borderRadius(4)
            .height(28)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              this.toggleSelectionMode();
            })

          Button('删除')
            .fontSize(12)
            .fontColor('#FFFFFF')
            .backgroundColor('#FF4D4F')
            .borderRadius(4)
            .height(28)
            .padding({ left: 12, right: 12 })
            .margin({ left: 8 })
            .enabled(this.selectedRecords.length > 0)
            .onClick(() => {
              this.deleteSelectedRecords();
            })
        } else {
          Button('选择')
            .fontSize(12)
            .fontColor('#1890FF')
            .backgroundColor('#F0F8FF')
            .borderRadius(4)
            .height(28)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              this.toggleSelectionMode();
            })
        }
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor('#FFFFFF')
    .border({
      width: { bottom: 1 },
      color: '#F0F0F0'
    })

    // Tab切换栏
    Row() {
      // 列表Tab
      Row() {
        Text('📋')
          .fontSize(14)
          .margin({ right: 4 })
        Text('列表')
          .fontSize(14)
          .fontColor(this.viewMode === ViewMode.LIST ? '#1890FF' : '#8C8C8C')
      }
      .layoutWeight(1)
      .height(40)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.viewMode === ViewMode.LIST ? '#F0F8FF' : 'transparent')
      .borderRadius(6)
      .onClick(() => {
        this.switchViewMode(ViewMode.LIST);
      })

      // 卡片Tab
      Row() {
        Text('🃏')
          .fontSize(14)
          .margin({ right: 4 })
        Text('卡片')
          .fontSize(14)
          .fontColor(this.viewMode === ViewMode.CARD ? '#1890FF' : '#8C8C8C')
      }
      .layoutWeight(1)
      .height(40)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.viewMode === ViewMode.CARD ? '#F0F8FF' : 'transparent')
      .borderRadius(6)
      .onClick(() => {
        this.switchViewMode(ViewMode.CARD);
      })

      // 时间轴Tab
      Row() {
        Text('⏰')
          .fontSize(14)
          .margin({ right: 4 })
        Text('时间轴')
          .fontSize(14)
          .fontColor(this.viewMode === ViewMode.TIMELINE ? '#1890FF' : '#8C8C8C')
      }
      .layoutWeight(1)
      .height(40)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.viewMode === ViewMode.TIMELINE ? '#F0F8FF' : 'transparent')
      .borderRadius(6)
      .onClick(() => {
        this.switchViewMode(ViewMode.TIMELINE);
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建加载视图
   */
  @Builder
  buildLoadingView() {
    Column() {
      LoadingProgress()
        .width(50)
        .height(50)
        .color('#CA3A32')
      
      Text('加载中...')
        .fontSize(16)
        .margin({ top: 16 })
        .fontColor('#666666')
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  /**
   * 构建空状态视图
   */
  @Builder
  buildEmptyView() {
    Column() {
      Image($r('app.media.ic_empty'))
        .width(20)
        .height(20)
        .opacity(0.5)
      
      Text('暂无记录')
        .fontSize(18)
        .fontColor('#999999')
        .margin({ top: 24 })
      
      Text('点击右上角"+"按钮添加记录')
        .fontSize(14)
        .fontColor('#CCCCCC')
        .margin({ top: 8 })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  /**
   * 构建记录列表
   */
  @Builder
  buildRecordList() {
    Scroll() {
      Column() {
        if (this.viewMode === ViewMode.LIST) {
          this.buildListView()
        } else if (this.viewMode === ViewMode.CARD) {
          this.buildCardView()
        } else if (this.viewMode === ViewMode.TIMELINE) {
          this.buildTimelineView()
        }
      }
      .padding(16)
    }
    .layoutWeight(1)
  }

  /**
   * 构建列表视图
   */
  @Builder
  buildListView() {
    Column() {
      ForEach(this.records, (record: HumanRecord, index: number) => {
        this.buildListItem(record, index)
      })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
  }

  /**
   * 构建卡片视图
   */
  @Builder
  buildCardView() {
    Column() {
      ForEach(this.records, (record: HumanRecord, index: number) => {
        this.buildCardItem(record, index)
      })
    }
    .width('100%')
  }

  /**
   * 构建时间轴视图
   */
  @Builder
  buildTimelineView() {
    Column() {
      ForEach(this.records, (record: HumanRecord, index: number) => {
        this.buildTimelineItem(record, index)
      })
    }
    .width('100%')
  }

  /**
   * 构建列表项
   */
  @Builder
  buildListItem(record: HumanRecord, index: number) {
    Row() {
      // 选择框（在选择模式下显示）
      if (this.isSelectionMode) {
        Column() {
          if (this.selectedRecords.includes(record.id)) {
            Text('✓')
              .fontSize(16)
              .fontColor('#FFFFFF')
              .width(20)
              .height(20)
              .textAlign(TextAlign.Center)
              .lineHeight(20)
              .backgroundColor('#1890FF')
              .borderRadius(10)
          } else {
            Text('')
              .width(20)
              .height(20)
              .border({
                width: 2,
                color: '#D9D9D9',
                radius: 10
              })
          }
        }
        .margin({ right: 12 })
        .onClick(() => {
          this.toggleRecordSelection(record.id);
        })
      }

      // 事件类型图标
      Column() {
        Text(this.getEventTypeConfig(record.eventType).icon)
          .fontSize(20)
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .lineHeight(36)
          .backgroundColor(this.getEventTypeConfig(record.eventType).color + '20')
          .borderRadius(18)
      }
      .alignItems(HorizontalAlign.Center)

      // 记录信息
      Column() {
        Row() {
          Text(record.type === RecordType.RECEIVED ? '收到' : '送出')
            .fontSize(11)
            .fontColor(record.type === RecordType.RECEIVED ? '#FF4D4F' : '#52C41A')
            .backgroundColor(record.type === RecordType.RECEIVED ? '#FFF2F0' : '#F6FFED')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(3)

          Text(this.getEventTypeConfig(record.eventType).name)
            .fontSize(13)
            .fontColor('#8C8C8C')
            .margin({ left: 6 })
        }
        .alignItems(VerticalAlign.Center)
        .margin({ bottom: 4 })

        Text(record.personName || this.getPersonInfo(record.personId)?.name || '未知')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#262626')
          .alignSelf(ItemAlign.Start)

        Text(new Date(record.eventTime).toLocaleDateString('zh-CN'))
          .fontSize(12)
          .fontColor('#8C8C8C')
          .alignSelf(ItemAlign.Start)
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })

      // 金额
      Column() {
        Text(`¥${Math.round(record.amount)}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(record.type === RecordType.RECEIVED ? '#FF4D4F' : '#52C41A')

        if (record.remark) {
          Text(record.remark)
            .fontSize(11)
            .fontColor('#8C8C8C')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.End)

      // 操作按钮（非选择模式下显示）
      if (!this.isSelectionMode) {
        Column() {
          Text('⋯')
            .fontSize(16)
            .fontColor('#8C8C8C')
            .onClick(() => {
              // 显示操作菜单
            })
        }
        .margin({ left: 8 })
      }
    }
    .width('100%')
    .padding(12)
    .alignItems(VerticalAlign.Center)
    .backgroundColor(this.selectedRecords.includes(record.id) ? '#F0F8FF' : '#FFFFFF')

    if (index < this.records.length - 1) {
      Divider()
        .color('#F0F0F0')
        .margin({ left: 12, right: 12 })
    }
  }

  /**
   * 构建卡片项
   */
  @Builder
  buildCardItem(record: HumanRecord, index: number) {
    Column() {
      Row() {
        // 选择框（在选择模式下显示）
        if (this.isSelectionMode) {
          Column() {
            if (this.selectedRecords.includes(record.id)) {
              Text('✓')
                .fontSize(14)
                .fontColor('#FFFFFF')
                .width(18)
                .height(18)
                .textAlign(TextAlign.Center)
                .lineHeight(18)
                .backgroundColor('#1890FF')
                .borderRadius(9)
            } else {
              Text('')
                .width(18)
                .height(18)
                .border({
                  width: 2,
                  color: '#D9D9D9',
                  radius: 9
                })
            }
          }
          .margin({ right: 12 })
          .onClick(() => {
            this.toggleRecordSelection(record.id);
          })
        }

        Text(this.getEventTypeConfig(record.eventType).icon)
          .fontSize(18)
          .margin({ right: 10 })

        Column() {
          Text(this.getEventTypeConfig(record.eventType).name)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
            .alignSelf(ItemAlign.Start)

          Text(record.personName || this.getPersonInfo(record.personId)?.name || '未知')
            .fontSize(13)
            .fontColor('#8C8C8C')
            .alignSelf(ItemAlign.Start)
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Text(`¥${Math.round(record.amount)}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(record.type === RecordType.RECEIVED ? '#52C41A' : '#FF4D4F')
      }
      .width('100%')
      .margin({ bottom: 10 })

      Row() {
        Text(record.type === RecordType.RECEIVED ? '收到' : '送出')
          .fontSize(11)
          .fontColor(record.type === RecordType.RECEIVED ? '#52C41A' : '#FF4D4F')
          .backgroundColor(record.type === RecordType.RECEIVED ? '#F6FFED' : '#FFF2F0')
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(3)

        Blank()

        Text(new Date(record.eventTime).toLocaleDateString('zh-CN'))
          .fontSize(11)
          .fontColor('#8C8C8C')
      }
      .width('100%')

      if (record.remark) {
        Text(record.remark)
          .fontSize(13)
          .fontColor('#8C8C8C')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 10 })
          .alignSelf(ItemAlign.Start)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.selectedRecords.includes(record.id) ? '#F0F8FF' : '#FFFFFF')
    .borderRadius(8)
    .margin({ bottom: 10 })
    .shadow({
      radius: 2,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 1
    })
  }

  /**
   * 构建时间轴项
   */
  @Builder
  buildTimelineItem(record: HumanRecord, index: number) {
    Row() {
      // 时间轴
      Column() {
        Circle({ width: 12, height: 12 })
          .fill(this.getEventTypeConfig(record.eventType).color)
          .margin({ bottom: 8 })

        if (index < this.records.length - 1) {
          Line()
            .width(2)
            .height(60)
            .backgroundColor('#E0E0E0')
        }
      }
      .alignItems(HorizontalAlign.Center)
      .margin({ right: 16 })

      // 内容
      Column() {
        Row() {
          Text(new Date(record.eventTime).toLocaleDateString('zh-CN'))
            .fontSize(12)
            .fontColor('#999999')

          Blank()

          Text(`¥${Math.round(record.amount)}`)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(record.type === RecordType.RECEIVED ? '#F44336' : '#4CAF50')
        }
        .width('100%')
        .margin({ bottom: 8 })

        Row() {
          Text(this.getEventTypeConfig(record.eventType).icon)
            .fontSize(16)
            .margin({ right: 8 })

          Column() {
            Text(this.getEventTypeConfig(record.eventType).name)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#333333')
              .alignSelf(ItemAlign.Start)

            Text(record.personName || this.getPersonInfo(record.personId)?.name || '未知')
              .fontSize(14)
              .fontColor('#666666')
              .alignSelf(ItemAlign.Start)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text(record.type === RecordType.RECEIVED ? '收到' : '送出')
            .fontSize(12)
            .fontColor(record.type === RecordType.RECEIVED ? '#F44336' : '#4CAF50')
            .backgroundColor(record.type === RecordType.RECEIVED ? '#E8F5E8' : '#FFEBEE')
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
            .borderRadius(4)
        }
        .width('100%')

        if (record.remark) {
          Text(record.remark)
            .fontSize(14)
            .fontColor('#666666')
            .margin({ top: 8 })
            .alignSelf(ItemAlign.Start)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建筛选面板
   */
  @Builder
  buildFilterPanel() {
    Column() {
      // 筛选内容
      Text('筛选条件')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 20 })

      // 这里可以添加具体的筛选选项
      Text('筛选功能开发中...')
        .fontSize(14)
        .fontColor('#999999')
        .alignSelf(ItemAlign.Start)

      // Spacer()

      // 操作按钮
      Row() {
        Button('重置')
          .fontSize(16)
          .fontColor('#666666')
          .backgroundColor('#F0F0F0')
          .borderRadius(8)
          .layoutWeight(1)
          .height(48)
          .onClick(() => {
            this.resetFilter();
          })

        Button('应用')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor('#CA3A32')
          .borderRadius(8)
          .layoutWeight(2)
          .height(48)
          .margin({ left: 12 })
          .onClick(() => {
            this.applyFilter();
          })
      }
      .width('100%')
    }
    .width('100%')
    .height('60%')
    .backgroundColor('#FFFFFF')
    .borderRadius({ topLeft: 20, topRight: 20 })
    .padding(20)
    .position({ x: 0, y: '40%' })
  }

  /**
   * 构建排序面板
   */
  @Builder
  buildSortPanel() {
    Column() {
      Text('排序方式')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 20 })

      // 排序选项
      Column() {
        this.buildSortOption('createTime', '创建时间')
        this.buildSortOption('eventTime', '事件时间')
        this.buildSortOption('amount', '金额')
        this.buildSortOption('name', '姓名')
      }
      .width('100%')

      // Spacer()

      // 操作按钮
      Row() {
        Button('取消')
          .fontSize(16)
          .fontColor('#666666')
          .backgroundColor('#F0F0F0')
          .borderRadius(8)
          .layoutWeight(1)
          .height(48)
          .onClick(() => {
            this.showSort = false;
          })

        Button('应用')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor('#CA3A32')
          .borderRadius(8)
          .layoutWeight(2)
          .height(48)
          .margin({ left: 12 })
          .onClick(() => {
            this.applySort();
          })
      }
      .width('100%')
    }
    .width('100%')
    .height('50%')
    .backgroundColor('#FFFFFF')
    .borderRadius({ topLeft: 20, topRight: 20 })
    .padding(20)
    .position({ x: 0, y: '50%' })
  }

  /**
   * 构建排序选项
   */
  @Builder
  buildSortOption(field: string, name: string) {
    Row() {
      Text(name)
        .fontSize(16)
        .fontColor('#333333')
        .layoutWeight(1)

      Row() {
        Button('升序')
          .fontSize(14)
          .fontColor(this.sortConfig.field === field && this.sortConfig.order === 'asc' ? '#FFFFFF' : '#CA3A32')
          .backgroundColor(this.sortConfig.field === field && this.sortConfig.order === 'asc' ? '#CA3A32' : '#F0F8FF')
          .borderRadius(6)
          .height(32)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            this.sortConfig = { field: field, order: 'asc' };
          })

        Button('降序')
          .fontSize(14)
          .fontColor(this.sortConfig.field === field && this.sortConfig.order === 'desc' ? '#FFFFFF' : '#CA3A32')
          .backgroundColor(this.sortConfig.field === field && this.sortConfig.order === 'desc' ? '#CA3A32' : '#F0F8FF')
          .borderRadius(6)
          .height(32)
          .padding({ left: 12, right: 12 })
          .margin({ left: 8 })
          .onClick(() => {
            this.sortConfig = { field: field, order: 'desc' };
          })
      }
    }
    .width('100%')
    .height(48)
    .alignItems(VerticalAlign.Center)
    .margin({ bottom: 8 })
  }
}
