/**
 * 批量记录页面
 * 支持连续记录和模板管理
 */

import { router } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { HumanRecord, Person, EventType, RelationshipType, RecordType, TemplateConfig, CustomEventType } from '../model/DataModels';
import { DataService } from '../service/DataService';
import { AutoBackupService } from '../service/AutoBackupService';
import { ThemeConstants } from '../common/ThemeConstants';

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
 * 批量记录项
 */
interface BatchRecordItem {
  id: string;
  personName: string;
  amount: number;
  eventType: EventType;
  customEventType?: string;
  relationshipType: RelationshipType;
  remark: string;
  isCompleted: boolean;
  isValid: boolean;
  errors: string[];
}

/**
 * 默认模板配置（不包含id）
 */
interface DefaultTemplateConfig {
  name: string;
  eventType: EventType;
  amount: number;
  relationshipType: RelationshipType;
  remark: string;
  isDefault: boolean;
}

/**
 * 批量记录页面
 */
@Entry
@Component
struct BatchRecordPage {
  @State private dataService: DataService = DataService.getInstance();
  @State private autoBackupService: AutoBackupService = AutoBackupService.getInstance();
  @State private batchRecords: BatchRecordItem[] = [];
  @State private isContinuousMode: boolean = false;
  @State private selectedTemplate: TemplateConfig | null = null;
  @State private templates: TemplateConfig[] = [];
  @State private isLoading: boolean = false;
  @State private showRelationshipTypePicker: boolean = false;
  @State private currentRecordIndex: number = -1;
  @State private pickerUpdateTrigger: number = 0;
  @State private customEventTypes: CustomEventType[] = [];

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
    this.initBatchRecords();
    this.loadTemplates();
    this.loadCustomEventTypes();
    this.setStatusBarColor();
  }

  onPageShow() {
    // 强制刷新主题缓存
    ThemeConstants.refreshTheme();
    // 重新加载自定义事件类型（可能在设置中已修改）
    this.loadCustomEventTypes();
    // 重新设置状态栏颜色（主题可能已更改）
    this.setStatusBarColor();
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
   * 初始化批量记录
   */
  private initBatchRecords(): void {
    this.batchRecords = [];
    this.addNewRecord();
  }

  /**
   * 切换连续模式
   */
  private toggleContinuousMode(): void {
    this.isContinuousMode = !this.isContinuousMode;
    if (this.isContinuousMode) {
      this.addNewRecord();
    }
  }

  /**
   * 添加新记录
   */
  private addNewRecord(): void {
    const newRecord: BatchRecordItem = {
      id: this.generateId(),
      personName: '',
      amount: 0,
      eventType: EventType.OTHER,
      relationshipType: RelationshipType.FRIEND,
      remark: '',
      isCompleted: false,
      isValid: false,
      errors: []
    };
    // 创建新数组来触发UI更新
    this.batchRecords = [...this.batchRecords, newRecord];
    console.info(`添加新记录，当前记录数量: ${this.batchRecords.length}`);
  }

  /**
   * 删除记录
   */
  private deleteRecord(index: number): void {
    // 创建新数组来触发UI更新
    this.batchRecords = this.batchRecords.filter((_, i) => i !== index);
    console.info(`删除记录，当前记录数量: ${this.batchRecords.length}`);
  }

  /**
   * 选择模板
   */
  private selectTemplate(template: TemplateConfig): void {
    this.selectedTemplate = template;
    // 应用模板到当前记录
    if (this.batchRecords.length > 0) {
      const currentRecord = this.batchRecords[this.batchRecords.length - 1];
      currentRecord.eventType = template.eventType as EventType;
      currentRecord.relationshipType = template.relationshipType as RelationshipType;
      currentRecord.amount = template.amount;
      currentRecord.remark = template.remark || '';
      this.validateRecord(currentRecord);
      // 触发UI更新
      this.batchRecords = [...this.batchRecords];
    }
  }

  /**
   * 完成当前记录
   */
  private completeCurrentRecord(index: number): void {
    try {
      if (index >= 0 && index < this.batchRecords.length) {
        const record = this.batchRecords[index];
        this.validateRecord(record);
        if (record.isValid) {
          record.isCompleted = true;
          // 触发UI更新
          this.batchRecords = [...this.batchRecords];
          
          if (this.isContinuousMode) {
            // 延迟添加新记录，避免布局冲突
            setTimeout(() => {
              this.addNewRecord();
            }, 100);
          }
        }
      }
    } catch (error) {
      console.error('完成记录时出错:', error);
    }
  }

  /**
   * 验证记录
   */
  private validateRecord(record: BatchRecordItem): void {
    const errors: string[] = [];
    
    if (!record.personName || record.personName.trim() === '') {
      errors.push('请输入姓名');
    }
    
    if (record.amount <= 0) {
      errors.push('请输入有效金额');
    }
    
    if (!record.eventType) {
      errors.push('请选择事件类型');
    }
    
    if (!record.relationshipType) {
      errors.push('请选择关系类型');
    }
    
    record.errors = errors;
    record.isValid = errors.length === 0;
  }


  /**
   * 关闭选择器
   */
  private closePicker(): void {
    console.info('开始关闭选择器');
    this.showRelationshipTypePicker = false;
    this.currentRecordIndex = -1;
    this.pickerUpdateTrigger++;
    console.info('选择器已关闭');
  }

  /**
   * 选择关系类型
   */
  private selectRelationshipType(index: number, relationshipType: RelationshipType): void {
    try {
      console.info(`开始选择关系类型: ${relationshipType} for record ${index}`);
      
      if (index >= 0 && index < this.batchRecords.length) {
        // 直接更新记录属性
        this.batchRecords[index].relationshipType = relationshipType;
        this.validateRecord(this.batchRecords[index]);
        
        // 触发UI更新
        this.batchRecords = [...this.batchRecords];
        console.info(`已选择关系类型: ${relationshipType} for record ${index}`);
      }
      
      // 关闭选择器
      this.closePicker();
    } catch (error) {
      console.error('选择关系类型时出错:', error);
      this.closePicker();
    }
  }

  /**
   * 批量应用模板
   */
  private applyTemplateToAll(): void {
    if (!this.selectedTemplate) {
      return;
    }

    for (const record of this.batchRecords) {
      if (!record.isCompleted) {
        record.eventType = this.selectedTemplate.eventType as EventType;
        record.relationshipType = this.selectedTemplate.relationshipType as RelationshipType;
        record.amount = this.selectedTemplate.amount;
        record.remark = this.selectedTemplate.remark || '';
        this.validateRecord(record);
      }
    }
    // 触发UI更新
    this.batchRecords = [...this.batchRecords];
  }

  /**
   * 创建HumanRecord对象
   */
  private createHumanRecord(record: BatchRecordItem, personId: string): HumanRecord {
    console.info(`创建HumanRecord: 姓名=${record.personName}, 金额=${record.amount}, personId=${personId}`);
    const humanRecord: HumanRecord = {
      id: this.generateId(),
      type: RecordType.SENT,
      eventType: record.eventType,
      amount: record.amount,
      eventTime: Date.now(),
      personId: personId,
      remark: record.remark,
      photos: [],
      customFields: new Map<string, string>(),
      createTime: Date.now(),
      updateTime: Date.now()
    };
    console.info(`HumanRecord创建完成: ${JSON.stringify(humanRecord)}`);
    return humanRecord;
  }


  /**
   * 批量保存
   */
  private async batchSave(): Promise<void> {
    // 验证所有记录
    for (const record of this.batchRecords) {
      this.validateRecord(record);
    }
    
    if (!this.validateBatchRecords()) {
      return;
    }

    this.isLoading = true;
    try {
      let successCount = 0;
      for (const record of this.batchRecords) {
        if (record.isCompleted && record.isValid) {
          console.info(`处理记录: 姓名=${record.personName}, 金额=${record.amount}`);
          const person = await this.findOrCreatePerson(record.personName, record.relationshipType);
          if (person) {
            console.info(`人物信息: id=${person.id}, name=${person.name}, relationshipType=${person.relationshipType}`);
            const humanRecord = this.createHumanRecord(record, person.id);
            await this.dataService.addRecord(humanRecord);
            successCount++;
            console.info(`成功保存记录: ${record.personName}, personId=${person.id}`);
          } else {
            console.error(`创建人物失败: ${record.personName}`);
          }
        }
      }
      
      if (successCount > 0) {
        // 显示成功提示
        console.info(`成功保存 ${successCount} 条记录`);
        
        // 验证数据是否正确保存
        try {
          console.info('开始验证保存的数据...');
          const allPersons = await this.dataService.getAllPersons();
          console.info(`数据库中的人物总数: ${allPersons.length}`);
          for (const person of allPersons) {
            console.info(`人物: id=${person.id}, name=${person.name}`);
          }
          
          const allRecords = await this.dataService.getAllRecords();
          console.info(`数据库中的记录总数: ${allRecords.length}`);
          for (const record of allRecords) {
            console.info(`记录: id=${record.id}, personId=${record.personId}, amount=${record.amount}`);
          }
        } catch (error) {
          console.error('验证数据时出错:', error);
        }
        
        // 延迟返回，确保数据已保存
        setTimeout(() => {
          router.back();
        }, 500);
      }
    } catch (error) {
      console.error('批量保存失败:', error);
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 查找或创建人物
   */
  private async findOrCreatePerson(name: string, relationshipType: RelationshipType): Promise<Person | null> {
    try {
      // 确保姓名不为空
      if (!name || name.trim() === '') {
        console.error('姓名为空，无法创建人物');
        return null;
      }
      
      const persons = await this.dataService.getAllPersons();
      const existingPerson = persons.find(p => p.name === name.trim());
      if (existingPerson) {
        console.info(`找到已存在的人物: ${existingPerson.name}`);
        return existingPerson;
      } else {
        // 创建新人物
        const newPerson: Person = {
          id: this.generateId(),
          name: name.trim(),
          relationshipType: relationshipType,
          relationshipTags: [],
          createTime: Date.now(),
          updateTime: Date.now()
        };
        console.info(`创建新人物: ${newPerson.name}`);
        const personId = await this.dataService.addPerson(newPerson);
        console.info(`新人物创建成功，ID: ${personId}`);
        
        // 重新获取创建的人物信息
        const createdPerson = await this.dataService.getPersonById(personId);
        if (createdPerson) {
          console.info(`获取到创建的人物: ${createdPerson.name}, ID: ${createdPerson.id}`);
          return createdPerson;
        } else {
          console.error('无法获取刚创建的人物信息');
          return null;
        }
      }
    } catch (error) {
      console.error('查找或创建人物失败:', error);
      return null;
    }
  }

  /**
   * 验证批量记录
   */
  private validateBatchRecords(): boolean {
    return this.batchRecords.some(record => record.isCompleted);
  }

  /**
   * 生成ID
   */
  private generateId(): string {
    return Date.now().toString() + Math.random().toString(36).substr(2, 9);
  }

  /**
   * 加载模板
   */
  private async loadTemplates(): Promise<void> {
    try {
      this.templates = await this.dataService.getAllTemplates();
      
      // 如果没有模板，创建一些默认模板
      if (this.templates.length === 0) {
        await this.createDefaultTemplates();
        this.templates = await this.dataService.getAllTemplates();
      }
    } catch (error) {
      console.error('加载模板失败:', error);
      this.templates = [];
    }
  }

  /**
   * 创建默认模板
   */
  private async createDefaultTemplates(): Promise<void> {
    const defaultTemplates: DefaultTemplateConfig[] = [
      {
        name: '婚礼随礼',
        eventType: EventType.WEDDING,
        amount: 500,
        relationshipType: RelationshipType.FRIEND,
        remark: '朋友婚礼随礼',
        isDefault: true
      },
      {
        name: '生日红包',
        eventType: EventType.BIRTHDAY,
        amount: 200,
        relationshipType: RelationshipType.FRIEND,
        remark: '朋友生日红包',
        isDefault: true
      },
      {
        name: '乔迁之喜',
        eventType: EventType.MOVING,
        amount: 300,
        relationshipType: RelationshipType.FRIEND,
        remark: '朋友乔迁随礼',
        isDefault: true
      },
      {
        name: '升学贺礼',
        eventType: EventType.GRADUATION,
        amount: 100,
        relationshipType: RelationshipType.RELATIVE,
        remark: '亲戚升学贺礼',
        isDefault: true
      },
      {
        name: '丧事贺礼',
        eventType: EventType.FUNERAL,
        amount: 100,
        relationshipType: RelationshipType.RELATIVE,
        remark: '丧事贺礼',
        isDefault: true
      },
      {
        name: '满月贺礼',
        eventType: EventType.FULL_MOON,
        amount: 100,
        relationshipType: RelationshipType.RELATIVE,
        remark: '满月贺礼',
        isDefault: true
      },
      {
        name: '其他贺礼',
        eventType: EventType.OTHER,
        amount: 100,
        relationshipType: RelationshipType.RELATIVE,
        remark: '其他贺礼',
        isDefault: true
      }
    ];

    for (const template of defaultTemplates) {
      try {
        const templateConfig: TemplateConfig = {
          id: this.generateId(),
          name: template.name,
          eventType: template.eventType,
          amount: template.amount,
          relationshipType: template.relationshipType,
          remark: template.remark,
          isDefault: template.isDefault
        };
        await this.dataService.addTemplate(templateConfig);
      } catch (error) {
        console.error('创建默认模板失败:', error);
      }
    }
  }

  /**
   * 获取事件类型名称
   */
  private getEventTypeName(eventType: EventType): string {
    const config = this.eventTypeConfigs.find(c => c.type === eventType);
    return config ? config.name : '其他';
  }

  /**
   * 获取事件类型图标
   */
  private getEventTypeIcon(eventType: string): string {
    const config = this.eventTypeConfigs.find(c => c.type === eventType as EventType);
    return config ? config.icon : '📝';
  }

  /**
   * 获取关系类型名称
   */
  private getRelationshipTypeName(relationshipType: RelationshipType): string {
    const config = this.relationshipConfigs.find(c => c.type === relationshipType);
    return config ? config.name : '其他';
  }

  build() {
    Stack() {
      // 主内容
      Column() {
        this.buildHeader()
        // this.buildModeToggle()
        this.buildTemplateSelector()
        
        // 记录列表区域
        Column() {
          this.buildRecordList()
        }
        .layoutWeight(1)
        
        // 底部按钮
        this.buildFooter()
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F5F5')
      
      // 关系类型选择器
      if (this.showRelationshipTypePicker) {
        this.buildRelationshipTypePicker()
      }
    }
    .width('100%')
    .height('100%')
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

      Text('批量录入')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

      Blank()

      Text(`${this.batchRecords.filter(r => r.isCompleted).length}/${this.batchRecords.length}`)
        .fontSize(14)
        .fontColor('#FFFFFF')
        .opacity(0.8)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(ThemeConstants.getPrimaryColor())
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetX: 0,
      offsetY: 2
    })
  }

  @Builder
  buildModeToggle() {
    Row() {
      Text('连续模式')
        .fontSize(16)
        .fontColor('#333333')

      Toggle({ type: ToggleType.Switch, isOn: this.isContinuousMode })
        .onChange((isOn: boolean) => {
          this.isContinuousMode = isOn;
        })

      Blank()

      Text('开启后自动添加下一条记录')
        .fontSize(12)
        .fontColor('#999999')
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor('#FFFFFF')
    .margin({ top: 8 })
  }

  @Builder
  buildTemplateItem(template: TemplateConfig) {
    Column() {
      Button() {
        Row() {
          Text(this.getEventTypeIcon(template.eventType))
            .fontSize(16)
            .margin({ right: 6 })
          
          Text(template.name)
            .fontSize(14)
        }
      }
      .fontColor(this.selectedTemplate?.id === template.id ? '#FFFFFF' : '#CA3A32')
      .backgroundColor(this.selectedTemplate?.id === template.id ? '#CA3A32' : '#F0F8FF')
      .borderRadius(16)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .onClick(() => {
        this.selectTemplate(template);
      })

      Text(`¥${template.amount}`)
        .fontSize(12)
        .fontColor('#666666')
        .margin({ top: 4 })
    }
    .width(120)
    .margin({ right: 12 })
  }

  @Builder
  buildTemplateSelector() {
    Column() {
      // Row() {
      //   Text('选择模板')
      //     .fontSize(16)
      //     .fontColor('#333333')
      //     .alignSelf(ItemAlign.Start)
      //
      //   Blank()
      //
      //   if (this.selectedTemplate) {
      //     Text(`已选择: ${this.selectedTemplate.name}`)
      //       .fontSize(12)
      //       .fontColor('#4CAF50')
      //   }
      // }
      // .width('100%')
      // .margin({ bottom: 8 })

      if (this.templates.length > 0) {
        Scroll() {
          Row() {
            ForEach(this.templates, (template: TemplateConfig) => {
              this.buildTemplateItem(template)
            })
          }
          .padding({ left: 16, right: 16 })
        }
        .height(80)
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
      } else {
        Text('暂无模板，将使用默认设置')
          .fontSize(14)
          .fontColor('#999999')
          .margin({ top: 8, bottom: 8 })
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .margin({ top: 8 })
    .padding({ top: 12, bottom: 12 })
  }

  @Builder
  buildRecordList() {
    Column() {
      // 添加记录按钮
      Row() {
        Button('+ 添加新记录')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor('#CA3A32')
          .borderRadius(8)
          .layoutWeight(1)
          .height(48)
          .onClick(() => {
            this.addNewRecord();
          })

        if (this.batchRecords.length > 0) {
          Button('批量应用模板')
            .fontSize(14)
            .fontColor('#CA3A32')
            .backgroundColor('#F0F8FF')
            .borderRadius(8)
            .margin({ left: 12 })
            .height(48)
            .onClick(() => {
              this.applyTemplateToAll();
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })

      Scroll() {
        Column() {
          ForEach(this.batchRecords, (record: BatchRecordItem, index: number) => {
            this.buildRecordItem(record, index)
          })
        }
        .padding({ left: 16, right: 16, top: 8, bottom: 100 })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .margin({ top: 8 })
  }

  @Builder
  buildRecordItem(record: BatchRecordItem, index: number) {
    Column() {
      Row() {
        Text(`记录 ${index + 1}`)
          .fontSize(16)
          .fontColor('#333333')

        Blank()

        if (record.isCompleted) {
          Image($r('app.media.ic_check'))
            .width(20)
            .height(20)
            .fillColor('#4CAF50')
        } else {
          Image($r('app.media.ic_add'))
            .width(20)
            .height(20)
            .fillColor('#FF9800')
        }
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })

      TextInput({ placeholder: '请输入姓名', text: record.personName })
        .width('100%')
        .height(40)
        .fontSize(16)
        .backgroundColor('#F8F8F8')
        .fontColor('#000000') // 改为黑色文字
        .placeholderColor('#999999') // 占位文字灰色
        .borderRadius(8)
        .margin({ bottom: 8 })
        .onChange((value: string) => {
          record.personName = value;
          this.validateRecord(record);
          // 触发UI更新
          this.batchRecords = [...this.batchRecords];
        })

      TextInput({ placeholder: '请输入金额', text: record.amount > 0 ? record.amount.toString() : '' })
        .width('100%')
        .height(40)
        .fontSize(16)
        .backgroundColor('#F8F8F8')
        .fontColor('#000000') // 改为黑色文字
        .placeholderColor('#999999') // 占位文字灰色
        .borderRadius(8)
        .margin({ bottom: 8 })
        .onChange((value: string) => {
          record.amount = parseFloat(value) || 0;
          this.validateRecord(record);
          // 触发UI更新
          this.batchRecords = [...this.batchRecords];
        })


      // 关系类型选择
      Row() {
        Text('关系类型:')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ right: 8 })

        Button(this.getRelationshipTypeName(record.relationshipType))
          .fontSize(14)
          .fontColor('#CA3A32')
          .backgroundColor('#F0F8FF')
          .borderRadius(16)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .onClick(() => {
            this.currentRecordIndex = index;
            this.showRelationshipTypePicker = true;
          })
      }
      .width('100%')
      .margin({ bottom: 8 })

      TextInput({ placeholder: '备注信息（可选）', text: record.remark })
        .width('100%')
        .height(40)
        .fontSize(16)
        .fontColor('#000000') // 改为黑色文字
        .placeholderColor('#999999') // 占位文字灰色
        .backgroundColor('#F8F8F8')
        .borderRadius(8)
        .margin({ bottom: 8 })
        .onChange((value: string) => {
          record.remark = value;
          // 触发UI更新
          this.batchRecords = [...this.batchRecords];
        })

      // 错误信息显示
      if (record.errors.length > 0) {
        Column() {
          ForEach(record.errors, (error: string) => {
            Text(error)
              .fontSize(12)
              .fontColor('#F44336')
              .margin({ bottom: 4 })
          })
        }
        .width('100%')
        .margin({ bottom: 8 })
      }

      Row() {
        Button('完成')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(record.isValid ? '#4CAF50' : '#CCCCCC')
          .borderRadius(6)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .enabled(record.isValid)
          .onClick(() => {
            try {
              this.completeCurrentRecord(index);
            } catch (error) {
              console.error('完成记录时出错:', error);
            }
          })

        Blank()

        Button('删除')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#F44336')
          .borderRadius(6)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .onClick(() => {
            this.deleteRecord(index);
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .padding(12)
    .margin({ bottom: 8 })
  }

  @Builder
  buildFooter() {
    Column() {
      // 统计信息
      Row() {
        Text(`已完成: ${this.batchRecords.filter(r => r.isCompleted).length}`)
          .fontSize(14)
          .fontColor('#4CAF50')

        Blank()

        Text(`总计: ${this.batchRecords.length}`)
          .fontSize(14)
          .fontColor('#666666')
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 8 })

      // 操作按钮
      Row() {
        Button('保存全部')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor(this.batchRecords.some(r => r.isCompleted) ? '#CA3A32' : '#CCCCCC')
          .borderRadius(8)
          .layoutWeight(1)
          .height(48)
          .enabled(this.batchRecords.some(r => r.isCompleted))
          .onClick(() => {
            this.batchSave();
          })

        Button('清空')
          .fontSize(16)
          .fontColor('#CA3A32')
          .backgroundColor('#F0F8FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(48)
          .margin({ left: 12 })
          .onClick(() => {
            this.initBatchRecords();
          })

      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .height(120)
    .justifyContent(FlexAlign.End)
  }


  @Builder
  buildRelationshipTypePicker() {
    Stack() {
      // 背景遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.closePicker();
        })

      // 选择器面板 - 固定在底部
      Column() {
        // 标题栏
        Row() {
          Text('选择关系类型')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')

          Blank()

          Button('取消')
            .fontSize(16)
            .fontColor('#CA3A32')
            .backgroundColor('transparent')
            .onClick(() => {
              this.closePicker();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor('#FFFFFF')

        // 选项列表
        Scroll() {
          Column() {
            ForEach(this.relationshipConfigs, (config: RelationshipConfig) => {
              Row() {
                Text(config.icon)
                  .fontSize(20)
                  .margin({ right: 12 })

                Text(config.name)
                  .fontSize(16)
                  .fontColor('#333333')
                  .layoutWeight(1)

                if (this.currentRecordIndex >= 0 && 
                    this.batchRecords[this.currentRecordIndex]?.relationshipType === config.type) {
                  Image($r('app.media.ic_check'))
                    .width(20)
                    .height(20)
                    .fillColor('#4CAF50')
                }
              }
              .width('100%')
              .padding({ left: 16, right: 16, top: 12, bottom: 12 })
              .backgroundColor('#FFFFFF')
              .onClick(() => {
                this.selectRelationshipType(this.currentRecordIndex, config.type);
              })
            })
          }
        }
        .layoutWeight(1)
        .backgroundColor('#F5F5F5')
      }
      .width('100%')
      .height(400)
      .backgroundColor('#F5F5F5')
      .borderRadius({ topLeft: 16, topRight: 16 })
      .position({ x: 0, y: 0 })
      .align(Alignment.Bottom)
    }
    .width('100%')
    .height('100%')
  }
}
