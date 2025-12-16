/**
 * 添加人情记录页面
 * 支持分步填写，降低用户认知负荷
 */

import { DataService } from '../service/DataService';
import { AutoBackupService } from '../service/AutoBackupService';
import { GiftAmountReferenceService, Region, GiftAmountReference, PersonalReference } from '../service/GiftAmountReferenceService';
import { HumanRecord, Person, RecordType, EventType, RelationshipType, CustomEventType } from '../model/DataModels';
import { ThemeConstants } from '../common/ThemeConstants';
import { router, promptAction } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';

/**
 * 事件类型配置接口
 */
interface EventTypeConfig {
  type: EventType;
  name: string;
  icon: string;
  color: string;
}

/**
 * 关系类型配置接口
 */
interface RelationshipConfig {
  type: RelationshipType;
  name: string;
  icon: string;
  color: string;
}

/**
 * 创建记录接口
 */
interface CreateRecord {
  type: RecordType;
  eventType: EventType;
  customEventType?: string;
  amount: number;
  eventTime: number;
  personId: string;
  location?: string;
  remark?: string;
  photos: string[];
  customFields: Map<string, string>;
}

/**
 * 创建人物接口
 */
interface CreatePerson {
  name: string;
  relationshipType: RelationshipType;
  relationshipTags: string[];
  phone?: string;
  avatar?: string;
  contactId?: string;
}

@Entry
@Component
struct AddRecordPage {
  @State recordType: RecordType = RecordType.SENT;
  @State eventType: EventType = EventType.WEDDING;
  @State customEventType: string = '';
  @State amount: string = '';
  @State eventTime: Date = new Date();
  @State selectedPerson: Person | null = null;
  @State personName: string = '';
  @State relationshipType: RelationshipType = RelationshipType.FRIEND;
  @State relationshipTags: string[] = [];
  @State location: string = '';
  @State remark: string = '';
  @State photos: string[] = [];
  @State loading: boolean = false;
  @State showPersonSelector: boolean = false;
  @State showEventTypeSelector: boolean = false;
  @State showTimePicker: boolean = false;
  @State personSelectionMode: 'existing' | 'new' = 'existing';
  @State personSearchText: string = '';
  
  // 礼金参考相关
  @State showGiftReferenceDialog: boolean = false;
  @State selectedRegion: Region = Region.OTHER;
  @State giftReference: GiftAmountReference | null = null;
  @State personalReference: PersonalReference | null = null;
  
  private dataService: DataService = DataService.getInstance();
  private autoBackupService: AutoBackupService = AutoBackupService.getInstance();
  private giftReferenceService: GiftAmountReferenceService = GiftAmountReferenceService.getInstance();
  @State persons: Person[] = [];
  @State quickAmounts: number[] = [100, 200, 500, 600, 1000];  // 快捷金额列表
  @State customEventTypes: CustomEventType[] = [];  // 自定义事件类型列表

  // 事件类型配置
  private eventTypeConfigs: EventTypeConfig[] = [
    { type: EventType.WEDDING, name: '婚礼', icon: '🎉', color: '#FF6B6B' },
    { type: EventType.FUNERAL, name: '丧礼', icon: '🕊️', color: '#4ECDC4' },
    { type: EventType.BIRTHDAY, name: '生日', icon: '🎂', color: '#45B7D1' },
    { type: EventType.FULL_MOON, name: '满月', icon: '👶', color: '#96CEB4' },
    { type: EventType.GRADUATION, name: '升学', icon: '🎓', color: '#FFEAA7' },
    { type: EventType.MOVING, name: '乔迁', icon: '🏠', color: '#DDA0DD' },
    { type: EventType.HOLIDAY, name: '节日', icon: '🎊', color: '#FFB347' },
    { type: EventType.VISIT_SICK, name: '探病', icon: '🏥', color: '#87CEEB' },
    { type: EventType.OTHER, name: '其他', icon: '📝', color: '#D3D3D3' }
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
    // 确保初始状态正确
    this.personSelectionMode = 'existing';
    this.personSearchText = '';

    // 加载自定义金额
    this.loadCustomAmounts();
    // 加载自定义事件类型
    this.loadCustomEventTypes();

    // 初始化人物列表
    this.loadPersons();
    
    // 处理URL参数（快速回礼功能）
    this.handleUrlParams();
    
    // 设置状态栏颜色
    this.setStatusBarColor();
  }

  /**
   * 处理URL参数
   */
  private async handleUrlParams() {
    try {
      const params = router.getParams() as Record<string, Object>;
      
      if (params && params['quickRecord']) {
        console.info('检测到快速记录参数:', JSON.stringify(params));
        
        // 设置记录类型
        if (params['recordType']) {
          this.recordType = params['recordType'] as RecordType;
        }
        
        // 设置事件类型
        if (params['eventType']) {
          this.eventType = params['eventType'] as EventType;
        }
        
        // 设置建议金额
        if (params['suggestedAmount']) {
          this.amount = params['suggestedAmount'].toString();
        }
        
        // 设置人物信息
        if (params['personId'] && params['personName']) {
          const personId = params['personId'] as string;
          const personName = params['personName'] as string;
          
          // 查找对应的人物
          const person = await this.dataService.getPersonById(personId);
          if (person) {
            this.selectedPerson = person;
            this.personName = person.name;
            this.relationshipType = person.relationshipType as RelationshipType;
            this.relationshipTags = [...person.relationshipTags];
          }
        }
        
        console.info('快速记录参数处理完成');
      }
    } catch (error) {
      console.error('处理URL参数失败:', JSON.stringify(error));
    }
  }

  onPageShow() {
    // 强制刷新主题缓存
    ThemeConstants.refreshTheme();
    // 重新加载自定义金额（可能在设置中已修改）
    this.loadCustomAmounts();
    // 重新加载自定义事件类型（可能在设置中已修改）
    this.loadCustomEventTypes();
    // 重新设置状态栏颜色（主题可能已更改）
    this.setStatusBarColor();
  }

  /**
   * 加载自定义金额
   */
  private loadCustomAmounts() {
    const settings = this.autoBackupService.getSettings();
    if (settings && settings.customAmounts && settings.customAmounts.length > 0) {
      this.quickAmounts = settings.customAmounts;
      console.info('加载自定义金额:', this.quickAmounts);
    } else {
      // 使用默认金额
      this.quickAmounts = [100, 200, 500, 600, 1000];
    }
  }

  /**
   * 加载自定义事件类型
   */
  private loadCustomEventTypes() {
    const settings = this.autoBackupService.getSettings();
    if (settings && settings.customEventTypes && settings.customEventTypes.length > 0) {
      this.customEventTypes = settings.customEventTypes;
      console.info('加载自定义事件类型:', this.customEventTypes);
    } else {
      this.customEventTypes = [];
    }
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
   * 加载人物列表
   */
  private async loadPersons() {
    try {
      const persons = await this.dataService.getAllPersons();
      console.info('人物列表加载完成，共', persons.length, '人');

      // 更新状态
      this.persons = persons;

      // 根据人物列表数量设置初始选择模式
      if (persons.length > 0) {
        this.personSelectionMode = 'existing';
        console.info('设置为选择已有人物模式');
      } else {
        this.personSelectionMode = 'new';
        console.info('设置为添加新人物模式');
      }

      // 清除搜索文本
      this.personSearchText = '';

      console.info('状态更新完成 - 人物数量:', this.persons.length, '选择模式:', this.personSelectionMode);
    } catch (error) {
      console.error('加载人物列表失败:', JSON.stringify(error));
      this.persons = [];
      this.personSelectionMode = 'new';
      this.personSearchText = '';
    }
  }

  /**
   * 保存记录
   */
  private async saveRecord() {
    if (!this.validateForm()) {
      return;
    }

    try {
      this.loading = true;

      // 如果选择了新人物，先创建人物
      let personId = this.selectedPerson?.id;
      if (!personId && this.personName.trim()) {
        const newPerson: CreatePerson = {
          name: this.personName.trim(),
          relationshipType: this.relationshipType,
          relationshipTags: this.relationshipTags,
          phone: '',
          avatar: '',
          contactId: ''
        };
        // 假设 DataService.addPerson 会返回创建后的 person.id
        const createdPerson = await this.dataService.addPerson(newPerson as Person);
        personId = createdPerson;
      }

      // 如果没有选择人物且没有输入姓名，使用默认人物
      if (!personId && !this.personName.trim()) {
        const defaultPerson: CreatePerson = {
          name: '未知',
          relationshipType: RelationshipType.OTHER,
          relationshipTags: [],
          phone: '',
          avatar: '',
          contactId: ''
        };
        const createdPerson = await this.dataService.addPerson(defaultPerson as Person);
        personId = createdPerson;
      }

      // 确保 personId 不为空
      if (!personId) {
        throw new Error('无法创建人物信息');
      }

      // 创建记录
      const record: CreateRecord = {
        type: this.recordType,
        eventType: this.eventType,
        customEventType: this.eventType === EventType.OTHER ? this.customEventType : undefined,
        amount: Math.round(parseFloat(this.amount)),
        eventTime: this.eventTime.getTime(),
        personId: personId,
        location: this.location.trim() || undefined,
        remark: this.remark.trim() || undefined,
        photos: this.photos,
        customFields: new Map<string, string>()
      };

      const humanRecord = this.createHumanRecord(record);
      await this.dataService.addRecord(humanRecord);

      // 保存成功，提示并返回
      promptAction.showToast({ 
        message: '保存成功',
        duration: 2000
      });
      
      // 延迟返回以便用户看到提示
      setTimeout(() => {
        router.back();
      }, 1000);
      
    } catch (error) {
      console.error('保存记录失败:', JSON.stringify(error));
      promptAction.showToast({ 
        message: '保存失败，请重试',
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 验证表单
   */
  private validateForm(): boolean {
    if (!this.amount.trim() || parseFloat(this.amount) <= 0) {
      // promptAction.showToast({ message: '请输入有效的金额' });
      return false;
    }
    if (this.personSelectionMode === 'new' && !this.personName.trim()) {
      // promptAction.showToast({ message: '请输入人物姓名' });
      return false;
    }
    return true;
  }

  /**
   * 选择人物
   */
  private selectPerson(person: Person) {
    this.selectedPerson = person;
    this.personName = person.name;
    this.relationshipType = person.relationshipType as RelationshipType;
    this.relationshipTags = [...person.relationshipTags];
    this.showPersonSelector = false;
  }

  /**
   * 清除人物选择
   */
  private clearPersonSelection() {
    this.selectedPerson = null;
    this.personName = '';
    this.relationshipType = RelationshipType.FRIEND;
    this.relationshipTags = [];
    this.personSearchText = '';
  }

  /**
   * 获取过滤后的人物列表
   */
  private getFilteredPersons(): Person[] {
    if (!this.persons || this.persons.length === 0) {
      return [];
    }
    if (!this.personSearchText.trim()) {
      return this.persons;
    }
    return this.persons.filter(person =>
    person.name.toLowerCase().includes(this.personSearchText.toLowerCase())
    );
  }

  /**
   * 选择事件类型
   */
  private selectEventType(eventType: EventType) {
    this.eventType = eventType;
    this.showEventTypeSelector = false;
    if (eventType !== EventType.OTHER) {
      this.customEventType = '';
    }
  }

  /**
   * 选择时间
   */
  private selectTime() {
    this.showTimePicker = true;
  }

  /**
   * 时间选择完成
   */
  private onTimeSelected(value: Date) {
    this.eventTime = value;
    this.showTimePicker = false;
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      // 内容区域
      Scroll() {
        Column() {
          // 基础信息
          this.buildBasicInfo()

          // 人物信息
          this.buildPersonInfo()

          // 时间信息
          this.buildTimeInfo()

          // 详细信息
          this.buildDetailInfo()
        }
        .padding(16)
      }
      .layoutWeight(1)

      // 底部操作按钮
      this.buildFooter()
      
      // 礼金参考对话框
      this.buildGiftReferenceDialog()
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

      Text('添加人情记录')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

      // 用弹性布局推到右侧，替代 Blank()（兼容低版本）
      Row()
        .layoutWeight(1)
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
   * 构建基础信息
   */
  @Builder
  buildBasicInfo() {
    Column() {
      Text('基础信息')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 20 })

      // 记录类型选择
      Column() {
        Text('记录类型')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 8 })

        Row() {
          Button(this.recordType === RecordType.SENT ? '送出' : '收到')
            .fontSize(16)
            .fontColor(this.recordType === RecordType.SENT ? '#FFFFFF' : '#CA3A32')
            .backgroundColor(this.recordType === RecordType.SENT ? '#CA3A32' : '#F0F8FF')
            .borderRadius(8)
            .layoutWeight(1)
            .onClick(() => {
              this.recordType = this.recordType === RecordType.SENT ? RecordType.RECEIVED : RecordType.SENT;
            })
        }
        .width('100%')
        .height(44)
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 事件类型选择
      Column() {
        Text('事件类型')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 8 })

        if (this.showEventTypeSelector) {
          Column() {
            Text('选择事件类型')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#333333')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 12 })

            // 系统事件类型网格
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              ForEach(this.eventTypeConfigs, (config: EventTypeConfig) => {
                Column() {
                  Text(config.icon)
                    .fontSize(24)
                    .margin({ bottom: 4 })

                  Text(config.name)
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#333333')
                    .textAlign(TextAlign.Center)
                }
                .width('20%')
                .height(60)
                .backgroundColor(this.eventType === config.type ? '#F0F8FF' : '#FFFFFF')
                .borderRadius(6)
                .margin({ right: 8, bottom: 8 })
                .justifyContent(FlexAlign.Center)
                .onClick(() => {
                  this.selectEventType(config.type);
                })
              })
            }
            .width('100%')

            // 自定义事件类型
            if (this.customEventTypes && this.customEventTypes.length > 0) {
              Column() {
                Text('自定义事件类型')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#666666')
                  .alignSelf(ItemAlign.Start)
                  .margin({ bottom: 8, top: 12 })

                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
                  ForEach(this.customEventTypes, (customEvent: CustomEventType) => {
                    Column() {
                      Text(customEvent.icon)
                        .fontSize(24)
                        .margin({ bottom: 4 })

                      Text(customEvent.name)
                        .fontSize(12)
                        .fontWeight(FontWeight.Medium)
                        .fontColor('#333333')
                        .textAlign(TextAlign.Center)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                    }
                    .width('20%')
                    .height(60)
                    .backgroundColor(this.customEventType === customEvent.name ? '#E6F7FF' : '#FFFFFF')
                    .borderRadius(6)
                    .border({
                      width: this.customEventType === customEvent.name ? 2 : 1,
                      color: this.customEventType === customEvent.name ? customEvent.color : '#E8E8E8'
                    })
                    .margin({ right: 8, bottom: 8 })
                    .justifyContent(FlexAlign.Center)
                    .onClick(() => {
                      this.eventType = EventType.OTHER;
                      this.customEventType = customEvent.name;
                      this.showEventTypeSelector = false;
                    })
                  })
                }
                .width('100%')
              }
              .width('100%')
            }

            // 手动输入自定义事件类型
            if (this.eventType === EventType.OTHER && !this.customEventType) {
              Column() {
                Text('或输入自定义事件类型')
                  .fontSize(14)
                  .fontColor('#666666')
                  .alignSelf(ItemAlign.Start)
                  .margin({ bottom: 8, top: 12 })

                TextInput({
                  placeholder: '请输入自定义事件类型',
                  text: this.customEventType
                })
                  .fontSize(16)
                  .fontColor('#000000') // 改为黑色文字
                  .placeholderColor('#999999') // 占位文字灰色
                  .onChange((value: string) => {
                    this.customEventType = value;
                  })
                  .width('100%')
                  .height(40)
                  .backgroundColor('#F8F9FA')
                  .borderRadius(6)
                  .padding({ left: 12, right: 12 })
              }
              .width('100%')
            }
          }
          .width('100%')
          .backgroundColor('#F8F9FA')
          .borderRadius(8)
          .padding(16)
          .margin({ bottom: 16 })
        } else {
          // 事件类型选择按钮
          Row() {
            Button(this.getEventTypeName())
              .fontSize(16)
              .fontColor('#CA3A32')
              .backgroundColor('#F0F8FF')
              .borderRadius(8)
              .layoutWeight(1)
              .onClick(() => {
                this.showEventTypeSelector = true;
              })

            Image($r('app.media.ic_more'))
              .width(20)
              .height(20)
              .fillColor('#CA3A32')
              .margin({ left: 8 })
              .onClick(() => {
                this.showEventTypeSelector = true;
              })
          }
          .width('100%')
          .height(44)
        }
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 金额输入
      Column() {
        Text('金额')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 8 })

        TextInput({ placeholder: '请输入金额', text: this.amount })
          .fontSize(16)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .type(InputType.Number)
          .onChange((value: string) => {
            this.amount = value;
          })
          .width('100%')
          .height(44)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })

        // 礼金参考按钮
        Button() {
          Row() {
            Text('💡')
              .fontSize(16)
              .margin({ right: 6 })
            
            Text('礼金参考')
              .fontSize(14)
              .fontColor('#1890FF')
          }
        }
        .backgroundColor('#E6F7FF')
        .borderRadius(8)
        .height(36)
        .margin({ top: 12 })
        .onClick(() => {
          this.showGiftReferenceDialog = true;
          this.loadGiftReference();
        })

        // 快捷金额按钮（支持横向滚动）
        Scroll() {
          Row() {
            ForEach(this.quickAmounts, (quickAmount: number) => {
              Button(`¥${quickAmount}`)
                .fontSize(14)
                .fontColor('#CA3A32')
                .backgroundColor('#F0F8FF')
                .borderRadius(6)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .margin({ right: 8 })
                .onClick(() => {
                  this.amount = quickAmount.toString();
                })
            })
          }
          .padding({ left: 2, right: 2 })
        }
        .width('100%')
        .margin({ top: 12 })
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Auto)
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建人物信息
   */
  @Builder
  buildPersonInfo() {
    Column() {
      Text('人物信息')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 20 })

      // 选择模式选项卡
      Row() {
        Button('选择已有人物')
          .fontSize(15)
          .fontColor(this.personSelectionMode === 'existing' ? '#FFFFFF' : '#CA3A32')
          .backgroundColor(this.personSelectionMode === 'existing' ? '#CA3A32' : '#F8F9FA')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .fontWeight(this.personSelectionMode === 'existing' ? FontWeight.Medium : FontWeight.Normal)
          .onClick(() => {
            this.personSelectionMode = 'existing';
            this.clearPersonSelection();
          })

        Button('添加新人物')
          .fontSize(15)
          .fontColor(this.personSelectionMode === 'new' ? '#FFFFFF' : '#CA3A32')
          .backgroundColor(this.personSelectionMode === 'new' ? '#CA3A32' : '#F8F9FA')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .margin({ left: 8 })
          .fontWeight(this.personSelectionMode === 'new' ? FontWeight.Medium : FontWeight.Normal)
          .onClick(() => {
            this.personSelectionMode = 'new';
            this.clearPersonSelection();
          })
      }
      .width('100%')
      .margin({ bottom: 20 })

      // 根据选择模式显示不同内容
      if (this.personSelectionMode === 'existing') {
        this.buildExistingPersonSelector()
      } else {
        this.buildNewPersonForm()
      }
    }
    .width('100%')
    .height(400)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建已有人物选择器
   */
  @Builder
  buildExistingPersonSelector() {
    Column() {
      if (this.persons && this.persons.length > 0) {
        Row() {
          Text(`共${this.persons.length}人`)
            .fontSize(14)
            .fontColor('#666666')
            .layoutWeight(1)
        }
        .width('100%')
        .margin({ bottom: 12 })

        // 搜索框
        TextInput({
          placeholder: '搜索人物姓名...',
          text: this.personSearchText
        })
          .fontSize(14)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .onChange((value: string) => {
            this.personSearchText = value;
          })
          .width('100%')
          .height(40)
          .backgroundColor('#F8F9FA')
          .borderRadius(6)
          .padding({ left: 12, right: 12 })
          .margin({ bottom: 16 })

        // 人物列表
        Scroll() {
          Column() {
            ForEach(this.getFilteredPersons(), (person: Person) => {
              Row() {
                Column() {
                  Text(person.name)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#333333')
                    .alignSelf(ItemAlign.Start)

                  Text(this.getRelationshipName(person.relationshipType))
                    .fontSize(12)
                    .fontColor('#999999')
                    .alignSelf(ItemAlign.Start)
                    .margin({ top: 2 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                if (this.selectedPerson?.id === person.id) {
                  Image($r('app.media.ic_check'))
                    .width(18)
                    .height(18)
                    .fillColor('#CA3A32')
                }
              }
              .width('100%')
              .height(50)
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              .backgroundColor(this.selectedPerson?.id === person.id ? '#F0F8FF' : '#FFFFFF')
              .borderRadius(6)
              .margin({ bottom: 4 })
              .onClick(() => {
                this.selectPerson(person);
              })
            })
          }
          .width('100%')
        }
        .layoutWeight(1)
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .border({ width: 1, color: '#E0E0E0' })
      } else {
        // 没有已有人物时的提示
        Column() {
          Image($r('app.media.ic_empty'))
            .width(60)
            .height(60)
            .margin({ bottom: 16 })

          Text('暂无已有人物')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ bottom: 8 })

          Text('点击"添加新人物"创建第一个联系人')
            .fontSize(12)
            .fontColor('#CCCCCC')
            .margin({ bottom: 16 })

          Button('切换到添加新人物')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor('#CA3A32')
            .borderRadius(6)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .onClick(() => {
              this.personSelectionMode = 'new';
            })
        }
        .width('100%')
        .height(160)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  /**
   * 构建新人物表单
   */
  @Builder
  buildNewPersonForm() {
    Column() {
      // 姓名输入
      Column() {
        TextInput({
          placeholder: '请输入姓名',
          text: this.personName
        })
          .fontSize(16)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .onChange((value: string) => {
            this.personName = value;
          })
          .width('100%')
          .height(48)
          .backgroundColor('#F8F9FA')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 20 })

      // 关系类型选择
      Column() {
        Text('关系类型')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 12 })

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(this.relationshipConfigs, (config: RelationshipConfig) => {
            Button(config.name)
              .fontSize(12)
              .fontColor(this.relationshipType === config.type ? '#FFFFFF' : '#CA3A32')
              .backgroundColor(this.relationshipType === config.type ? '#CA3A32' : '#F0F8FF')
              .borderRadius(6)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                this.relationshipType = config.type;
              })
          })
        }
        .width('100%')
      }
      .width('100%')
    }
    .width('100%')
  }

  /**
   * 构建时间信息
   */
  @Builder
  buildTimeInfo() {
    Column() {
      Text('时间信息')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 20 })

      // 内联日期选择
      if (this.showTimePicker) {
        Column() {
          Text('选择日期')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333333')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 16 })

          // 日期选择
          DatePicker({
            start: new Date('1900-01-01'),
            end: new Date('2099-12-31'),
            selected: this.eventTime
          })
            .onChange((value: DatePickerResult) => {
              const year = value.year ?? new Date().getFullYear();
              const month = value.month ?? new Date().getMonth();
              const day = value.day ?? new Date().getDate();
              this.eventTime = new Date(year, month, day);
            })
            .width('100%')
            .height(200)
            .margin({ bottom: 16 })

          // 快捷时间选择
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            Button('今天')
              .fontSize(12)
              .fontColor('#CA3A32')
              .backgroundColor('#F0F8FF')
              .borderRadius(6)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                this.eventTime = new Date();
              })

            Button('昨天')
              .fontSize(12)
              .fontColor('#CA3A32')
              .backgroundColor('#F0F8FF')
              .borderRadius(6)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                const yesterday = new Date();
                yesterday.setDate(yesterday.getDate() - 1);
                this.eventTime = yesterday;
              })

            Button('上周')
              .fontSize(12)
              .fontColor('#CA3A32')
              .backgroundColor('#F0F8FF')
              .borderRadius(6)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                const lastWeek = new Date();
                lastWeek.setDate(lastWeek.getDate() - 7);
                this.eventTime = lastWeek;
              })

            Button('确认')
              .fontSize(12)
              .fontColor('#FFFFFF')
              .backgroundColor('#CA3A32')
              .borderRadius(6)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .onClick(() => {
                this.showTimePicker = false;
              })
          }
          .width('100%')
        }
        .width('100%')
        .backgroundColor('#F8F9FA')
        .borderRadius(8)
        .padding(16)
        .margin({ bottom: 16 })
      } else {
        Column() {
          Button(this.eventTime.toLocaleDateString('zh-CN'))
            .fontSize(16)
            .fontColor('#CA3A32')
            .backgroundColor('#F0F8FF')
            .borderRadius(8)
            .width('100%')
            .height(44)
            .onClick(() => {
              this.showTimePicker = true;
            })
        }.width('100%')
      }

      // 快捷时间选择
      Column() {
        Text('快捷选择')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 12, top: 20 })

        Row() {
          Button('今天')
            .fontSize(14)
            .fontColor('#CA3A32')
            .backgroundColor('#F0F8FF')
            .borderRadius(6)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .margin({ right: 8 })
            .onClick(() => {
              this.eventTime = new Date();
            })

          Button('昨天')
            .fontSize(14)
            .fontColor('#CA3A32')
            .backgroundColor('#F0F8FF')
            .borderRadius(6)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .margin({ right: 8 })
            .onClick(() => {
              const yesterday = new Date();
              yesterday.setDate(yesterday.getDate() - 1);
              this.eventTime = yesterday;
            })

          Button('上周')
            .fontSize(14)
            .fontColor('#CA3A32')
            .backgroundColor('#F0F8FF')
            .borderRadius(6)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .onClick(() => {
              const lastWeek = new Date();
              lastWeek.setDate(lastWeek.getDate() - 7);
              this.eventTime = lastWeek;
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建详细信息
   */
  @Builder
  buildDetailInfo() {
    Column() {
      Text('详细信息')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 24 })

      // 地点
      Column() {
        Text('地点（可选）')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 12 })

        TextInput({ placeholder: '请输入地点' })
          .fontSize(16)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .onChange((value: string) => {
            this.location = value;
          })
          .width('100%')
          .height(48)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 24 })

      // 备注
      Column() {
        Text('备注（可选）')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 12 })

        TextArea({ placeholder: '请输入备注信息' })
          .fontSize(16)
          .fontColor('#000000') // 改为黑色文字
          .placeholderColor('#999999') // 占位文字灰色
          .onChange((value: string) => {
            this.remark = value;
          })
          .width('100%')
          .height(100)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .padding(16)
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
  }

  /**
   * 构建底部操作按钮
   */
  @Builder
  buildFooter() {
    Row() {
      Button('保存记录')
        .fontSize(16)
        .fontColor('#FFFFFF')
        .backgroundColor(this.validateForm() ? '#CA3A32' : '#D3D3D3') // 未验证通过时灰色
        .borderRadius(8)
        .layoutWeight(1)
        .height(48)
        .enabled(this.validateForm())
        .onClick(() => {
          this.saveRecord();
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
  }

  /**
   * 获取事件类型名称
   */
  private getEventTypeName(): string {
    if (this.eventType === EventType.OTHER && this.customEventType) {
      return this.customEventType;
    }
    const config = this.eventTypeConfigs.find(c => c.type === this.eventType);
    return config ? config.name : '选择事件类型';
  }

  /**
   * 获取关系类型名称
   */
  private getRelationshipName(type: RelationshipType): string {
    const config = this.relationshipConfigs.find(c => c.type === type);
    return config ? config.name : '其他';
  }

  /**
   * 生成唯一ID
   */
  private generateId(): string {
    return Date.now().toString() + Math.random().toString(36).substr(2, 9);
  }

  /**
   * 创建HumanRecord对象
   */
  private createHumanRecord(record: CreateRecord): HumanRecord {
    const humanRecord: HumanRecord = {
      id: this.generateId(),
      type: record.type,
      eventType: record.eventType,
      customEventType: record.customEventType,
      amount: record.amount,
      eventTime: record.eventTime,
      personId: record.personId,
      location: record.location,
      remark: record.remark,
      photos: record.photos,
      customFields: record.customFields,
      createTime: Date.now(),
      updateTime: Date.now()
    };
    return humanRecord;
  }

  /**
   * 获取事件类型描述
   */
  private getEventTypeDescription(type: EventType): string {
    switch (type) {
      case EventType.WEDDING:
        return '结婚典礼';
      case EventType.FUNERAL:
        return '丧葬仪式';
      case EventType.BIRTHDAY:
        return '生日庆祝';
      case EventType.FULL_MOON:
        return '满月酒席';
      case EventType.GRADUATION:
        return '升学庆祝';
      case EventType.MOVING:
        return '乔迁新居';
      case EventType.HOLIDAY:
        return '节日庆祝';
      case EventType.VISIT_SICK:
        return '探病慰问';
      case EventType.OTHER:
        return '其他事件';
      default:
        return '其他事件';
    }
  }

  /**
   * 加载礼金参考
   */
  private async loadGiftReference() {
    try {
      // 获取社会参考
      this.giftReference = this.giftReferenceService.getReference(
        this.selectedRegion,
        this.eventType,
        this.relationshipType
      );
      
      // 获取个人历史参考
      if (this.selectedPerson) {
        this.personalReference = await this.giftReferenceService.getPersonalReference(this.selectedPerson.id);
      } else {
        this.personalReference = null;
      }
    } catch (error) {
      console.error('加载礼金参考失败:', JSON.stringify(error));
    }
  }

  /**
   * 构建礼金参考对话框
   */
  @Builder
  buildGiftReferenceDialog() {
    if (this.showGiftReferenceDialog) {
      Stack() {
        // 遮罩层
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('rgba(0, 0, 0, 0.5)')
          .onClick(() => {
            this.showGiftReferenceDialog = false;
          })

        // 对话框内容 - 使用Column布局，固定在底部
        Column() {
          Column() {
            // 标题
            Row() {
              Text('💡 礼金参考')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor('#262626')
              
              Blank()
              
              Text('✕')
                .fontSize(24)
                .fontColor('#8C8C8C')
                .onClick(() => {
                  this.showGiftReferenceDialog = false;
                })
            }
            .width('100%')
            .padding(20)
            .backgroundColor('#FFFFFF')

            Scroll() {
              Column() {
                // 地区选择
                this.buildRegionSelector()
                
                // 社会参考
                if (this.giftReference) {
                  this.buildSocialReference()
                }
                
                // 个人历史参考
                if (this.personalReference) {
                  this.buildPersonalReferenceCard()
                }
                
                // 说明
                this.buildReferenceNote()
              }
              .width('100%')
              .padding({ left: 20, right: 20, bottom: 20 })
            }
            .layoutWeight(1)
            .backgroundColor('#F5F5F5')
          }
          .width('100%')
          .height('75%')
          .backgroundColor('#FFFFFF')
          .borderRadius({ topLeft: 16, topRight: 16 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
      .zIndex(999)
    }
  }

  /**
   * 构建地区选择器
   */
  @Builder
  buildRegionSelector() {
    Column() {
      Text('选择地区')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(this.giftReferenceService.getAllRegions(), (region: Region) => {
          Button(this.giftReferenceService.getRegionName(region))
            .fontSize(12)
            .fontColor(this.selectedRegion === region ? '#FFFFFF' : '#1890FF')
            .backgroundColor(this.selectedRegion === region ? '#1890FF' : '#E6F7FF')
            .borderRadius(16)
            .height(32)
            .padding({ left: 12, right: 12 })
            .margin({ right: 8, bottom: 8 })
            .onClick(() => {
              this.selectedRegion = region;
              this.loadGiftReference();
            })
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建社会参考卡片
   */
  @Builder
  buildSocialReference() {
    Column() {
      Text('📊 社会参考')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      // 推荐金额
      Column() {
        Text('推荐金额')
          .fontSize(12)
          .fontColor('#8C8C8C')
          .margin({ bottom: 8 })
        
        Text(`¥${this.giftReference!.recommendedAmount}`)
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor(ThemeConstants.getPrimaryColor())
          .margin({ bottom: 8 })
        
        Text(this.giftReference!.description)
          .fontSize(12)
          .fontColor('#595959')
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding(20)
      .backgroundColor('#FFF7E6')
      .borderRadius(12)
      .margin({ bottom: 12 })

      // 金额范围
      Row() {
        Column() {
          Text('参考范围')
            .fontSize(12)
            .fontColor('#8C8C8C')
            .margin({ bottom: 4 })
          
          Text(`¥${this.giftReference!.minAmount} - ¥${this.giftReference!.maxAmount}`)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#262626')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F5F5F5')
      .borderRadius(8)
      .margin({ bottom: 12 })

      // 热门金额
      Column() {
        Text('热门金额')
          .fontSize(12)
          .fontColor('#8C8C8C')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 8 })
        
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(this.giftReference!.popularAmounts, (amount: number) => {
            Button(`¥${amount}`)
              .fontSize(14)
              .fontColor(ThemeConstants.getPrimaryColor())
              .backgroundColor('#FFF2F0')
              .borderRadius(8)
              .height(36)
              .padding({ left: 16, right: 16 })
              .margin({ right: 8, bottom: 8 })
              .onClick(() => {
                this.amount = amount.toString();
                this.showGiftReferenceDialog = false;
              })
          })
        }
        .width('100%')
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建个人历史参考卡片
   */
  @Builder
  buildPersonalReferenceCard() {
    Column() {
      Text('📝 个人历史参考')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#262626')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 12 })

      // 基于历史的建议
      Column() {
        Text(`基于与${this.personalReference!.personName}的${this.personalReference!.totalCount}次往来`)
          .fontSize(12)
          .fontColor('#595959')
          .margin({ bottom: 12 })
        
        Row() {
          Column() {
            Text('上次金额')
              .fontSize(11)
              .fontColor('#8C8C8C')
              .margin({ bottom: 4 })
            
            Text(`¥${Math.round(this.personalReference!.lastAmount)}`)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#262626')
          }
          .layoutWeight(1)
          
          Column() {
            Text('平均金额')
              .fontSize(11)
              .fontColor('#8C8C8C')
              .margin({ bottom: 4 })
            
            Text(`¥${Math.round(this.personalReference!.averageAmount)}`)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#262626')
          }
          .layoutWeight(1)
          
          Column() {
            Text('建议金额')
              .fontSize(11)
              .fontColor('#8C8C8C')
              .margin({ bottom: 4 })
            
            Text(`¥${Math.round(this.personalReference!.suggestedAmount)}`)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(ThemeConstants.getPrimaryColor())
          }
          .layoutWeight(1)
        }
        .width('100%')
        
        // 快速使用建议金额
        Button('使用建议金额')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(ThemeConstants.getPrimaryColor())
          .borderRadius(8)
          .width('100%')
          .height(40)
          .margin({ top: 16 })
          .onClick(() => {
            this.amount = Math.round(this.personalReference!.suggestedAmount).toString();
            this.showGiftReferenceDialog = false;
          })
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#E6F7FF')
      .borderRadius(12)
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
  }

  /**
   * 构建参考说明
   */
  @Builder
  buildReferenceNote() {
    Column() {
      Text('💡 温馨提示')
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor('#8C8C8C')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })
      
      Text('• 以上金额仅供参考，具体金额请根据实际情况决定')
        .fontSize(11)
        .fontColor('#999999')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 4 })
      
      Text('• 礼金数额应考虑双方关系、地区习俗、个人经济状况等因素')
        .fontSize(11)
        .fontColor('#999999')
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 4 })
      
      Text('• 选择吉利数字如666、888、1000等更受欢迎')
        .fontSize(11)
        .fontColor('#999999')
        .alignSelf(ItemAlign.Start)
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFBE6')
    .borderRadius(12)
  }
}
