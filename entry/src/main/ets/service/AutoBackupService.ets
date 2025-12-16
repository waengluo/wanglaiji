/**
 * 自动备份服务
 * 负责定时自动备份数据
 */

import { DataSyncService } from './DataSyncService';
import { AppSettings, ViewMode, RecordType } from '../model/DataModels';
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

/**
 * 自动备份服务类
 */
export class AutoBackupService {
  private static instance: AutoBackupService;
  private dataSyncService: DataSyncService;
  private backupTimer: number | null = null;
  private settings: AppSettings | null = null;
  private preferencesStore: preferences.Preferences | null = null;

  private readonly SETTINGS_NAME = 'app_settings';
  private readonly CHECK_INTERVAL = 60 * 60 * 1000; // 每小时检查一次

  private constructor() {
    this.dataSyncService = DataSyncService.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): AutoBackupService {
    if (!AutoBackupService.instance) {
      AutoBackupService.instance = new AutoBackupService();
    }
    return AutoBackupService.instance;
  }

  /**
   * 初始化自动备份服务
   */
  public async init(context: common.UIAbilityContext): Promise<void> {
    try {
      // 获取preferences实例
      this.preferencesStore = await preferences.getPreferences(context, this.SETTINGS_NAME);
      
      // 加载设置
      await this.loadSettings();
      
      // 启动自动备份检查
      this.startAutoBackupCheck(context);
      
      console.info('自动备份服务初始化完成');
    } catch (error) {
      console.error('自动备份服务初始化失败:', JSON.stringify(error));
    }
  }

  /**
   * 加载设置
   */
  private async loadSettings(): Promise<void> {
    try {
      if (!this.preferencesStore) return;

      const settingsStr = await this.preferencesStore.get('settings', '');
      if (settingsStr) {
        this.settings = JSON.parse(settingsStr as string);
      } else {
        // 使用默认设置
        this.settings = {
          theme: 'auto',
          themeColorId: 'orange',  // 默认活力橙主题
          fontSize: 'medium',
          viewMode: ViewMode.LIST,
          defaultRecordType: RecordType.SENT,
          customAmounts: [100, 200, 500, 600, 1000],  // 默认快捷金额
          customEventTypes: [],  // 默认无自定义事件类型
          reciprocationGrowthRate: 1.0,  // 默认待回礼比例1.0
          autoBackup: true,
          autoBackupFrequency: 'daily',
          maxBackupCount: 7,
          lastBackupTime: 0,
          biometricAuth: false,
          notificationEnabled: true,
          syncEnabled: false
        };
      }
    } catch (error) {
      console.error('加载设置失败:', error);
    }
  }

  /**
   * 保存设置
   */
  public async saveSettings(settings: AppSettings): Promise<void> {
    try {
      if (!this.preferencesStore) return;

      this.settings = settings;
      await this.preferencesStore.put('settings', JSON.stringify(settings));
      await this.preferencesStore.flush();
      
      console.info('设置已保存');
    } catch (error) {
      console.error('保存设置失败:', error);
    }
  }

  /**
   * 获取当前设置
   */
  public getSettings(): AppSettings | null {
    return this.settings;
  }

  /**
   * 启动自动备份检查
   */
  private startAutoBackupCheck(context: common.UIAbilityContext): void {
    // 立即执行一次检查
    this.checkAndBackup(context);

    // 定时检查
    this.backupTimer = setInterval(() => {
      this.checkAndBackup(context);
    }, this.CHECK_INTERVAL);

    console.info('自动备份检查已启动');
  }

  /**
   * 停止自动备份检查
   */
  public stopAutoBackupCheck(): void {
    if (this.backupTimer !== null) {
      clearInterval(this.backupTimer);
      this.backupTimer = null;
      console.info('自动备份检查已停止');
    }
  }

  /**
   * 检查并执行备份
   */
  private async checkAndBackup(context: common.UIAbilityContext): Promise<void> {
    try {
      if (!this.settings || !this.settings.autoBackup) {
        console.info('自动备份未启用');
        return;
      }

      const now = Date.now();
      const lastBackupTime = this.settings.lastBackupTime || 0;
      const frequency = this.settings.autoBackupFrequency || 'daily';

      // 计算备份间隔
      let backupInterval = 24 * 60 * 60 * 1000; // 默认每天
      switch (frequency) {
        case 'daily':
          backupInterval = 24 * 60 * 60 * 1000;
          break;
        case 'weekly':
          backupInterval = 7 * 24 * 60 * 60 * 1000;
          break;
        case 'monthly':
          backupInterval = 30 * 24 * 60 * 60 * 1000;
          break;
      }

      // 检查是否需要备份
      if (now - lastBackupTime >= backupInterval) {
        console.info('开始自动备份...');
        await this.performBackup(context);
      } else {
        const remainingTime = backupInterval - (now - lastBackupTime);
        const remainingHours = Math.floor(remainingTime / (60 * 60 * 1000));
        console.info(`距离下次备份还有 ${remainingHours} 小时`);
      }
    } catch (error) {
      console.error('检查备份失败:', error);
    }
  }

  /**
   * 执行备份
   */
  private async performBackup(context: common.UIAbilityContext): Promise<void> {
    try {
      // 创建备份
      const backupPath = await this.dataSyncService.createBackup(context);
      console.info('自动备份成功:', backupPath);

      // 更新最后备份时间
      if (this.settings) {
        this.settings.lastBackupTime = Date.now();
        await this.saveSettings(this.settings);
      }

      // 清理旧备份
      await this.cleanupOldBackups(context);

    } catch (error) {
      console.error('自动备份失败:', error);
    }
  }

  /**
   * 手动触发备份
   */
  public async triggerBackup(context: common.UIAbilityContext): Promise<string> {
    const backupPath = await this.dataSyncService.createBackup(context);
    
    // 更新最后备份时间
    if (this.settings) {
      this.settings.lastBackupTime = Date.now();
      await this.saveSettings(this.settings);
    }

    return backupPath;
  }

  /**
   * 清理旧备份
   */
  private async cleanupOldBackups(context: common.UIAbilityContext): Promise<void> {
    try {
      const maxCount = this.settings?.maxBackupCount || 7;
      const backupList = await this.dataSyncService.getBackupList(context);

      // 如果备份数量超过限制，删除最旧的
      if (backupList.length > maxCount) {
        const toDelete = backupList.slice(maxCount);
        for (const backupName of toDelete) {
          try {
            const backupPath = `${context.filesDir}/backup/${backupName}`;
            const fileIo = await import('@kit.CoreFileKit');
            await fileIo.fileIo.unlink(backupPath);
            console.info('删除旧备份:', backupName);
          } catch (error) {
            console.warn('删除备份失败:', backupName, error);
          }
        }
      }
    } catch (error) {
      console.error('清理旧备份失败:', error);
    }
  }

  /**
   * 获取下次备份时间
   */
  public getNextBackupTime(): number {
    if (!this.settings || !this.settings.autoBackup) {
      return 0;
    }

    const lastBackupTime = this.settings.lastBackupTime || 0;
    const frequency = this.settings.autoBackupFrequency || 'daily';

    let backupInterval = 24 * 60 * 60 * 1000; // 默认每天
    switch (frequency) {
      case 'daily':
        backupInterval = 24 * 60 * 60 * 1000;
        break;
      case 'weekly':
        backupInterval = 7 * 24 * 60 * 60 * 1000;
        break;
      case 'monthly':
        backupInterval = 30 * 24 * 60 * 60 * 1000;
        break;
    }

    return lastBackupTime + backupInterval;
  }

  /**
   * 格式化时间
   */
  public formatTime(timestamp: number): string {
    if (!timestamp) return '从未备份';
    
    const date = new Date(timestamp);
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    const hours = String(date.getHours()).padStart(2, '0');
    const minutes = String(date.getMinutes()).padStart(2, '0');
    
    return `${year}-${month}-${day} ${hours}:${minutes}`;
  }
}

