/**
 * 提醒通知服务
 * 负责检查到期提醒并发送通知
 */

import { notificationManager } from '@kit.NotificationKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { DrinkReminderService } from './DrinkReminderService';
import { DrinkReminder, DrinkReminderStatus } from '../model/DataModels';

// 使用 AppStorage 进行页面间通信
PersistentStorage.persistProp('reminderUpdateFlag', 0);

/**
 * 提醒通知服务类
 */
export class ReminderNotificationService {
  private static instance: ReminderNotificationService;
  private drinkReminderService: DrinkReminderService;
  private checkInterval: number = -1;
  private readonly CHECK_INTERVAL_MS = 60 * 1000; // 每分钟检查一次
  private notifiedReminderIds: Set<string> = new Set(); // 已通知的提醒ID

  private constructor() {
    this.drinkReminderService = DrinkReminderService.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): ReminderNotificationService {
    if (!ReminderNotificationService.instance) {
      ReminderNotificationService.instance = new ReminderNotificationService();
    }
    return ReminderNotificationService.instance;
  }

  /**
   * 启动提醒检查
   */
  public startReminderCheck(): void {
    console.info('启动提醒检查服务...');
    
    // 立即执行一次检查
    this.checkAndNotifyReminders();
    
    // 设置定时检查
    if (this.checkInterval !== -1) {
      clearInterval(this.checkInterval);
    }
    
    this.checkInterval = setInterval(() => {
      this.checkAndNotifyReminders();
    }, this.CHECK_INTERVAL_MS);
    
    console.info('提醒检查服务已启动，检查间隔:', this.CHECK_INTERVAL_MS, 'ms');
  }

  /**
   * 停止提醒检查
   */
  public stopReminderCheck(): void {
    if (this.checkInterval !== -1) {
      clearInterval(this.checkInterval);
      this.checkInterval = -1;
      console.info('提醒检查服务已停止');
    }
  }

  /**
   * 检查并通知到期的提醒
   */
  private async checkAndNotifyReminders(): Promise<void> {
    try {
      console.info('开始检查到期提醒...');
      
      // 获取所有待处理的提醒
      const reminders = await this.drinkReminderService.getAllReminders(DrinkReminderStatus.PENDING);
      const now = Date.now();
      
      for (const reminder of reminders) {
        // 检查是否到期（提醒时间在当前时间之前）
        if (reminder.reminderTime <= now) {
          // 检查是否已经通知过
          if (!this.notifiedReminderIds.has(reminder.id)) {
            console.info('发现到期提醒:', reminder.title);
            await this.notifyReminder(reminder);
            this.notifiedReminderIds.add(reminder.id);
          }
        }
      }
    } catch (error) {
      console.error('检查提醒失败:', JSON.stringify(error));
    }
  }

  /**
   * 发送提醒通知
   */
  private async notifyReminder(reminder: DrinkReminder): Promise<void> {
    try {
      // 1. 发送系统通知
      await this.sendSystemNotification(reminder);
      
      // 2. 显示弹框提醒
      await this.showDialogReminder(reminder);
    } catch (error) {
      console.error('发送提醒通知失败:', JSON.stringify(error));
    }
  }

  /**
   * 发送系统通知
   */
  private async sendSystemNotification(reminder: DrinkReminder): Promise<void> {
    try {
      console.info('发送系统通知:', reminder.title);

      // 创建通知内容
      const notificationRequest: notificationManager.NotificationRequest = {
        id: this.hashCode(reminder.id), // 使用提醒ID的哈希值作为通知ID
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: '🍺 请酒提醒',
            text: reminder.title,
            additionalText: reminder.remark || '时间到了，请及时处理'
          }
        },
        // 使用服务提醒类型，确保能在锁屏和通知栏显示
        notificationSlotType: notificationManager.SlotType.SERVICE_INFORMATION,
        // 设置为立即发送
        deliveryTime: new Date().getTime(),
        // 显示发送时间
        showDeliveryTime: true
      };

      // 发布通知
      await notificationManager.publish(notificationRequest);
      console.info('系统通知发送成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error('发送系统通知失败:', err.code, err.message);
      
      // 如果是权限问题，提示用户
      if (err.code === 1600001 || err.code === 201) {
        console.warn('通知权限未授予，请在系统设置中开启通知权限');
      }
    }
  }

  /**
   * 显示弹框提醒
   */
  private async showDialogReminder(reminder: DrinkReminder): Promise<void> {
    try {
      console.info('显示弹框提醒:', reminder.title);
      
      promptAction.showDialog({
        title: '🍺 请酒提醒',
        message: `${reminder.title}\n\n${reminder.remark || '时间到了，请及时处理'}`,
        buttons: [
          {
            text: '稍后提醒',
            color: '#8C8C8C'
          },
          {
            text: '标记完成',
            color: '#52C41A'
          }
        ]
      }).then((data) => {
        if (data.index === 1) {
          // 用户点击了"标记完成"
          this.drinkReminderService.completeReminder(reminder.id)
            .then(() => {
              promptAction.showToast({
                message: '已标记为完成',
                duration: 2000
              });
              // 触发首页刷新
              this.notifyHomePageRefresh();
            })
            .catch((error: Error) => {
              console.error('标记完成失败:', JSON.stringify(error));
            });
        } else {
          // 用户点击了"稍后提醒"，延迟10分钟后再提醒
          console.info('用户选择稍后提醒');
          // 从已通知集合中移除，下次检查时会再次提醒
          setTimeout(() => {
            this.notifiedReminderIds.delete(reminder.id);
          }, 10 * 60 * 1000); // 10分钟后移除
        }
      }).catch((error: BusinessError) => {
        console.error('显示对话框失败:', error.code, error.message);
      });
    } catch (error) {
      console.error('显示弹框提醒失败:', JSON.stringify(error));
    }
  }

  /**
   * 请求通知权限
   */
  public async requestNotificationPermission(): Promise<boolean> {
    try {
      console.info('请求通知权限...');
      
      // 检查通知是否启用
      const isEnabled = await notificationManager.isNotificationEnabled();
      
      if (!isEnabled) {
        console.warn('通知权限未启用，需要用户手动开启');
        
        // 提示用户开启通知权限
        promptAction.showDialog({
          title: '提示',
          message: '需要开启通知权限才能接收请酒提醒通知，是否前往设置？',
          buttons: [
            {
              text: '取消',
              color: '#8C8C8C'
            },
            {
              text: '去设置',
              color: '#1890FF'
            }
          ]
        }).then((data) => {
          if (data.index === 1) {
            // TODO: 跳转到系统设置页面
            console.info('用户选择前往设置');
          }
        });
        
        return false;
      }
      
      console.info('通知权限已启用');
      return true;
    } catch (error) {
      const err = error as BusinessError;
      console.error('请求通知权限失败:', err.code, err.message);
      return false;
    }
  }

  /**
   * 清除已通知记录（用于测试）
   */
  public clearNotifiedRecords(): void {
    this.notifiedReminderIds.clear();
    console.info('已清除所有已通知记录');
  }

  /**
   * 手动触发检查（用于测试）
   */
  public async manualCheck(): Promise<void> {
    console.info('手动触发提醒检查');
    await this.checkAndNotifyReminders();
  }

  /**
   * 通知首页刷新
   */
  private notifyHomePageRefresh(): void {
    try {
      // 更新标志，触发首页监听
      const currentFlag = AppStorage.get<number>('reminderUpdateFlag') || 0;
      AppStorage.setOrCreate('reminderUpdateFlag', currentFlag + 1);
      console.info('已触发首页刷新标志:', currentFlag + 1);
    } catch (error) {
      console.error('触发首页刷新失败:', JSON.stringify(error));
    }
  }

  /**
   * 计算字符串的哈希值
   */
  private hashCode(str: string): number {
    let hash = 0;
    if (str.length === 0) return hash;
    for (let i = 0; i < str.length; i++) {
      const char = str.charCodeAt(i);
      hash = ((hash << 5) - hash) + char;
      hash = hash & hash; // Convert to 32bit integer
    }
    return Math.abs(hash);
  }
}

