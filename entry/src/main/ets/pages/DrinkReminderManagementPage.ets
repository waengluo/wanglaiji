/**
 * 请酒提醒管理页面
 * 提供提醒的添加、编辑、删除、查看功能
 */

import { router, promptAction } from '@kit.ArkUI';
import { DrinkReminder, DrinkReminderStatus } from '../model/DataModels';
import { DrinkReminderService, CreateDrinkReminderInput, UpdateDrinkReminderInput } from '../service/DrinkReminderService';
import { ThemeConstants } from '../common/ThemeConstants';
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

@Entry
@Component
struct DrinkReminderManagementPage {
  @State reminders: DrinkReminder[] = [];
  @State filteredReminders: DrinkReminder[] = [];
  @State loading: boolean = true;
  @State currentFilter: DrinkReminderStatus | 'all' = 'all';
  @State showAddDialog: boolean = false;
  @State editingReminder: DrinkReminder | null = null;
  @State primaryColor: string = '#CA3A32';  // 主题主色调

  // 表单字段
  @State formTitle: string = '';
  @State formRemark: string = '';
  @State formDate: Date = new Date();
  
  private reminderService: DrinkReminderService = DrinkReminderService.getInstance();

  aboutToAppear() {
    this.loadThemeColor();
    this.loadReminders();
    this.setStatusBarColor();
  }

  /**
   * 加载主题颜色
   */
  private loadThemeColor() {
    ThemeConstants.refreshTheme();
    this.primaryColor = ThemeConstants.getPrimaryColor();
    console.info('Index: 加载主题颜色 -', this.primaryColor);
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
          statusBarColor: this.primaryColor
        });
      }
    } catch (error) {
      console.error('设置状态栏颜色失败:', JSON.stringify(error));
    }
  }

  /**
   * 加载提醒列表
   */
  private async loadReminders() {
    try {
      this.loading = true;
      this.reminders = await this.reminderService.getAllReminders();
      this.applyFilter();
    } catch (error) {
      console.error('加载提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '加载失败',
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 应用筛选
   */
  private applyFilter() {
    if (this.currentFilter === 'all') {
      this.filteredReminders = this.reminders;
    } else {
      this.filteredReminders = this.reminders.filter(r => r.status === this.currentFilter);
    }
  }

  /**
   * 显示添加对话框
   */
  private showAddReminderDialog() {
    this.editingReminder = null;
    this.formTitle = '';
    this.formRemark = '';
    this.formDate = new Date();
    this.showAddDialog = true;
  }

  /**
   * 显示编辑对话框
   */
  private showEditDialog(reminder: DrinkReminder) {
    this.editingReminder = reminder;
    this.formTitle = reminder.title;
    this.formRemark = reminder.remark || '';
    this.formDate = new Date(reminder.reminderTime);
    this.showAddDialog = true;
  }

  /**
   * 保存提醒
   */
  private async saveReminder() {
    if (!this.formTitle.trim()) {
      promptAction.showToast({
        message: '请输入标题',
        duration: 2000
      });
      return;
    }

    try {
      if (this.editingReminder) {
        // 编辑模式
        const updates: UpdateDrinkReminderInput = {
          title: this.formTitle,
          remark: this.formRemark,
          reminderTime: this.formDate.getTime()
        };
        await this.reminderService.updateReminder(this.editingReminder.id, updates);
        promptAction.showToast({
          message: '更新成功',
          duration: 2000
        });
      } else {
        // 添加模式
        const input: CreateDrinkReminderInput = {
          title: this.formTitle,
          remark: this.formRemark,
          reminderTime: this.formDate.getTime(),
          status: DrinkReminderStatus.PENDING
        };
        await this.reminderService.addReminder(input);
        promptAction.showToast({
          message: '添加成功',
          duration: 2000
        });
      }
      
      this.showAddDialog = false;
      await this.loadReminders();
    } catch (error) {
      console.error('保存提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '保存失败',
        duration: 2000
      });
    }
  }

  /**
   * 删除提醒
   */
  private async deleteReminder(id: string) {
    try {
      await this.reminderService.deleteReminder(id);
      promptAction.showToast({
        message: '已删除',
        duration: 2000
      });
      await this.loadReminders();
    } catch (error) {
      console.error('删除提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '删除失败',
        duration: 2000
      });
    }
  }

  /**
   * 完成提醒
   */
  private async completeReminder(id: string) {
    try {
      await this.reminderService.completeReminder(id);
      promptAction.showToast({
        message: '已标记为完成',
        duration: 2000
      });
      await this.loadReminders();
    } catch (error) {
      console.error('完成提醒失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '操作失败',
        duration: 2000
      });
    }
  }

  build() {
    Column() {
      // 顶部标题栏
      this.buildHeader()

      if (this.loading) {
        this.buildLoadingView()
      } else {
        Column() {
          // 筛选标签
          this.buildFilterTabs()
          
          // 提醒列表
          this.buildReminderList()
        }
        .width('100%')
        .layoutWeight(1)
      }

      // 添加/编辑对话框
      if (this.showAddDialog) {
        this.buildAddDialog()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FA')
  }

  /**
   * 构建顶部标题栏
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

      Text('请酒提醒')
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
          this.showAddReminderDialog();
        })
    }
    .width('100%')
    .height(60)
    .padding({ left: 20, right: 20 })
    .backgroundColor(this.primaryColor)
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建加载视图
   */
  @Builder
  buildLoadingView() {
    Column() {
      LoadingProgress()
        .width(40)
        .height(40)
        .color('#1890FF')
      
      Text('加载中...')
        .fontSize(14)
        .margin({ top: 12 })
        .fontColor('#8C8C8C')
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  /**
   * 构建筛选标签
   */
  @Builder
  buildFilterTabs() {
    Row() {
      this.buildFilterTab('all', '全部', this.reminders.length)
      this.buildFilterTab(DrinkReminderStatus.PENDING, '待处理', 
        this.reminders.filter(r => r.status === DrinkReminderStatus.PENDING).length)
      this.buildFilterTab(DrinkReminderStatus.COMPLETED, '已完成',
        this.reminders.filter(r => r.status === DrinkReminderStatus.COMPLETED).length)
      this.buildFilterTab(DrinkReminderStatus.CANCELLED, '已取消',
        this.reminders.filter(r => r.status === DrinkReminderStatus.CANCELLED).length)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建单个筛选标签
   */
  @Builder
  buildFilterTab(status: DrinkReminderStatus | 'all', label: string, count: number) {
    Column() {
      Text(label)
        .fontSize(14)
        .fontColor(this.currentFilter === status ? '#FA8C16' : '#595959')
        .fontWeight(this.currentFilter === status ? FontWeight.Bold : FontWeight.Normal)
        .margin({ bottom: 4 })
      
      Text(`${count}`)
        .fontSize(12)
        .fontColor(this.currentFilter === status ? '#FA8C16' : '#8C8C8C')
      
      if (this.currentFilter === status) {
        Divider()
          .width(20)
          .height(2)
          .color('#FA8C16')
          .margin({ top: 4 })
      }
    }
    .layoutWeight(1)
    .padding({ top: 8, bottom: 8 })
    .onClick(() => {
      this.currentFilter = status;
      this.applyFilter();
    })
  }

  /**
   * 构建提醒列表
   */
  @Builder
  buildReminderList() {
    if (this.filteredReminders.length === 0) {
      Column() {
        Text('🍷')
          .fontSize(48)
          .opacity(0.3)
          .margin({ bottom: 12 })
        
        Text('暂无提醒')
          .fontSize(16)
          .fontColor('#8C8C8C')
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    } else {
      Scroll() {
        Column() {
          ForEach(this.filteredReminders, (reminder: DrinkReminder) => {
            this.buildReminderCard(reminder)
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 16 })
      }
      .width('100%')
      .layoutWeight(1)
    }
  }

  /**
   * 构建提醒卡片
   */
  @Builder
  buildReminderCard(reminder: DrinkReminder) {
    Column() {
      Row() {
        // 左侧图标和信息
        Row() {
          Column() {
            Text('🍺')
              .fontSize(24)
          }
          .width(48)
          .height(48)
          .backgroundColor('#FFF7E6')
          .borderRadius(24)
          .justifyContent(FlexAlign.Center)

          Column() {
            Text(reminder.title)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#262626')
              .margin({ bottom: 4 })
            
            if (reminder.remark) {
              Text(reminder.remark)
                .fontSize(13)
                .fontColor('#8C8C8C')
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ bottom: 4 })
            }
            
            Row() {
              Text('⏰')
                .fontSize(12)
                .margin({ right: 4 })
              
              Text(this.formatDateTime(reminder.reminderTime))
                .fontSize(13)
                .fontColor(this.isOverdue(reminder.reminderTime) ? '#FF4D4F' : '#52C41A')
            }
            
            // 状态标签
            Text(this.getStatusText(reminder.status))
              .fontSize(11)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getStatusColor(reminder.status))
              .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              .borderRadius(4)
              .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .margin({ left: 12 })
        }
        .layoutWeight(1)
        .alignItems(VerticalAlign.Top)
      }
      .width('100%')
      .padding(16)

      // 操作按钮
      if (reminder.status === DrinkReminderStatus.PENDING) {
        Divider()
          .color('#F0F0F0')
        
        Row() {
          // 编辑按钮
          Row() {
            Text('✏️')
              .fontSize(14)
              .margin({ right: 4 })
            Text('编辑')
              .fontSize(14)
              .fontColor('#1890FF')
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ top: 12, bottom: 12 })
          .onClick(() => {
            this.showEditDialog(reminder);
          })

          Divider()
            .vertical(true)
            .height(20)
            .color('#F0F0F0')

          // 完成按钮
          Row() {
            Text('✓')
              .fontSize(14)
              .margin({ right: 4 })
            Text('完成')
              .fontSize(14)
              .fontColor('#52C41A')
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ top: 12, bottom: 12 })
          .onClick(() => {
            this.completeReminder(reminder.id);
          })

          Divider()
            .vertical(true)
            .height(20)
            .color('#F0F0F0')

          // 删除按钮
          Row() {
            Text('✕')
              .fontSize(14)
              .margin({ right: 4 })
            Text('删除')
              .fontSize(14)
              .fontColor('#FF4D4F')
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
          .padding({ top: 12, bottom: 12 })
          .onClick(() => {
            this.deleteReminder(reminder.id);
          })
        }
        .width('100%')
      } else {
        Divider()
          .color('#F0F0F0')
        
        Row() {
          // 删除按钮
          Row() {
            Text('✕')
              .fontSize(14)
              .margin({ right: 4 })
            Text('删除')
              .fontSize(14)
              .fontColor('#FF4D4F')
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ top: 12, bottom: 12 })
          .onClick(() => {
            this.deleteReminder(reminder.id);
          })
        }
        .width('100%')
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建添加/编辑对话框
   */
  @Builder
  buildAddDialog() {
    Column() {
      Column() {
        // 对话框标题
        Row() {
          Text(this.editingReminder ? '编辑提醒' : '添加提醒')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#262626')
          
          Blank()
          
          Text('✕')
            .fontSize(24)
            .fontColor('#8C8C8C')
            .onClick(() => {
              this.showAddDialog = false;
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#FFFFFF')

        Divider()

        // 表单内容
        Column() {
          // 标题输入
          Column() {
            Text('标题 *')
              .fontSize(14)
              .fontColor('#595959')
              .margin({ bottom: 8 })
            
            TextInput({ text: this.formTitle, placeholder: '请输入标题' })
              .fontSize(14)
              .backgroundColor('#F5F5F5')
              .fontColor('#000000') // 改为黑色文字
              .placeholderColor('#999999') // 占位文字灰色
              .onChange((value: string) => {
                this.formTitle = value;
              })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: 16 })

          // 备注输入
          Column() {
            Text('备注')
              .fontSize(14)
              .fontColor('#595959')
              .margin({ bottom: 8 })
            
            TextArea({ text: this.formRemark, placeholder: '请输入备注信息' })
              .fontSize(14)
              .height(80)
              .backgroundColor('#F5F5F5')
              .fontColor('#000000') // 改为黑色文字
              .placeholderColor('#999999') // 占位文字灰色
              .onChange((value: string) => {
                this.formRemark = value;
              })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: 16 })

          // 提醒时间
          Column() {
            Text('提醒时间 *')
              .fontSize(14)
              .fontColor('#595959')
              .margin({ bottom: 8 })
            
            Row() {
              Text(this.formatDateTime(this.formDate.getTime()))
                .fontSize(14)
                .fontColor('#262626')
                .layoutWeight(1)
              
              Button('选择时间')
                .fontSize(14)
                .height(36)
                .backgroundColor('#FA8C16')
                .onClick(() => {
                  this.showDateTimePicker();
                })
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: 24 })

          // 按钮
          Row() {
            Button('取消')
              .fontSize(16)
              .fontColor('#595959')
              .backgroundColor('#F5F5F5')
              .layoutWeight(1)
              .height(44)
              .onClick(() => {
                this.showAddDialog = false;
              })
            
            Button('保存')
              .fontSize(16)
              .fontColor('#FFFFFF')
              .backgroundColor('#FA8C16')
              .layoutWeight(1)
              .height(44)
              .margin({ left: 12 })
              .onClick(() => {
                this.saveReminder();
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#FFFFFF')
      }
      .width('90%')
      .backgroundColor('#FFFFFF')
      .borderRadius(12)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showAddDialog = false;
    })
  }

  /**
   * 显示日期时间选择器
   */
  private showDateTimePicker() {
    DatePickerDialog.show({
      start: new Date('1900-1-1'),
      end: new Date('2100-12-31'),
      selected: this.formDate,
      lunar: false,
      onAccept: (value: DatePickerResult) => {
        const date = new Date(value.year as number, (value.month as number), value.day as number);
        // 保留原来的时间
        date.setHours(this.formDate.getHours());
        date.setMinutes(this.formDate.getMinutes());
        this.formDate = date;
        
        // 选择完日期后，继续选择时间
        this.showTimePicker();
      }
    });
  }

  /**
   * 显示时间选择器
   */
  private showTimePicker() {
    TimePickerDialog.show({
      selected: this.formDate,
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult) => {
        this.formDate.setHours(value.hour as number);
        this.formDate.setMinutes(value.minute as number);
        this.formDate.setSeconds(0);
        this.formDate = new Date(this.formDate.getTime());
      }
    });
  }

  /**
   * 格式化日期时间
   */
  private formatDateTime(timestamp: number): string {
    const date = new Date(timestamp);
    return date.toLocaleString('zh-CN', {
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit'
    });
  }

  /**
   * 判断是否过期
   */
  private isOverdue(timestamp: number): boolean {
    return timestamp < Date.now();
  }

  /**
   * 获取状态文本
   */
  private getStatusText(status: DrinkReminderStatus): string {
    switch (status) {
      case DrinkReminderStatus.PENDING:
        return '待处理';
      case DrinkReminderStatus.COMPLETED:
        return '已完成';
      case DrinkReminderStatus.CANCELLED:
        return '已取消';
      default:
        return '未知';
    }
  }

  /**
   * 获取状态颜色
   */
  private getStatusColor(status: DrinkReminderStatus): string {
    switch (status) {
      case DrinkReminderStatus.PENDING:
        return '#FA8C16';
      case DrinkReminderStatus.COMPLETED:
        return '#52C41A';
      case DrinkReminderStatus.CANCELLED:
        return '#8C8C8C';
      default:
        return '#D9D9D9';
    }
  }
}

