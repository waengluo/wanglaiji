/**
 * 数据管理页面
 * 提供数据备份、恢复、导入导出功能
 */

import { AppInitService } from '../service/AppInitService';
import { DataSyncService, ExportData, ImportResult, CleanupResult, ImportMode } from '../service/DataSyncService';
import { StorageStats, StorageStatsImpl } from '../model/StorageStatsImpl';
import { ThemeConstants } from '../common/ThemeConstants';
import { router, promptAction } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';


@Entry
@Component
struct DataManagementPage {
  @State loading: boolean = false;
  @State backupList: string[] = [];
  @State exportList: string[] = [];
  @State storageStats: StorageStats | null = null;
  @State showBackupDialog: boolean = false;
  @State showRestoreDialog: boolean = false;
  @State showExportDialog: boolean = false;
  @State showImportDialog: boolean = false;
  @State showCleanupDialog: boolean = false;
  @State selectedBackupFile: string = '';
  @State exportFormat: 'json' | 'csv' | 'excel' = 'json';
  @State showExportListDialog: boolean = false;

  private appInitService: AppInitService = AppInitService.getInstance();
  private dataSyncService: DataSyncService = DataSyncService.getInstance();

  aboutToAppear() {
    this.loadData();
    this.setStatusBarColor();
  }

  onPageShow() {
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
      const context = getContext(this) as common.UIAbilityContext;
      await this.dataSyncService.init(context);
      this.backupList = await this.dataSyncService.getBackupList(context);
      this.exportList = await this.getExportList();
      this.storageStats = await this.dataSyncService.getStorageStats(context);
      this.loading = false;
    } catch (error) {
      console.error('加载数据失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  /**
   * 获取导出文件列表
   */
  private async getExportList(): Promise<string[]> {
    try {
      const exportDir = await this.getPublicDocumentsPath();
      const files = fileIo.listFileSync(exportDir);
      return files.sort().reverse(); // 按时间倒序
    } catch (error) {
      console.error('获取导出文件列表失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 获取公共文档目录
   * 在HarmonyOS中，使用应用沙箱内的Documents目录
   * 用户可以通过文件管理器访问：我的手机 > 内部存储 > Android/data/应用包名/files/Documents
   */
  private async getPublicDocumentsPath(): Promise<string> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      // 使用应用缓存目录下的Documents文件夹
      // 这个路径在文件管理器中可访问
      const documentsPath = `${context.cacheDir}/Documents/wanglaiji_exports`;
      
      // 确保目录存在
      try {
        await fileIo.stat(documentsPath);
        console.info('文档目录已存在:', documentsPath);
      } catch (error) {
        console.info('创建文档目录:', documentsPath);
        await fileIo.mkdir(documentsPath, true);
      }
      
      return documentsPath;
    } catch (error) {
      console.error('获取文档目录失败:', JSON.stringify(error));
      throw new Error('获取文档目录失败');
    }
  }

  /**
   * 创建备份
   */
  private async createBackup() {
    try {
      this.loading = true;
      const context = getContext(this) as common.UIAbilityContext;
      
      // 获取备份前的数据统计
      const exportData = await this.dataSyncService.exportAllData();
      
      // 创建备份
      const backupPath = await this.dataSyncService.createBackup(context);
      await this.loadData(); // 刷新列表
      
      // 显示备份成功信息
      this.showBackupSuccessDialog(exportData, backupPath);
      
    } catch (error) {
      console.error('创建备份失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '备份创建失败',
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 显示备份成功对话框
   */
  private showBackupSuccessDialog(exportData: ExportData, backupPath: string) {
    const fileName = backupPath.substring(backupPath.lastIndexOf('/') + 1);
    
    promptAction.showDialog({
      title: '✅ 备份成功',
      message: `备份文件已创建：${fileName}\n\n📊 备份内容：\n• 人物数据：${exportData.persons.length} 个\n• 往来记录：${exportData.records.length} 条\n• 总金额：¥${exportData.metadata.totalAmount}\n\n💾 文件位置：\n应用私有目录/backup/\n\n💡 提示：\n可以通过"恢复"按钮恢复此备份`,
      buttons: [
        {
          text: '知道了',
          color: '#1890FF'
        }
      ]
    });
  }

  /**
   * 显示恢复备份确认对话框
   */
  private showRestoreConfirmDialog(backupName: string) {
    promptAction.showDialog({
      title: '⚠️ 恢复备份',
      message: `即将恢复备份：${backupName}\n\n📊 恢复说明：\n• 会导入备份中的人物数据\n• 会导入备份中的往来记录\n• 已存在的数据会被跳过\n• 不会删除现有数据\n\n💡 建议：\n如果要完全恢复到备份状态，请先清空数据库\n\n确定要恢复此备份吗？`,
      buttons: [
        {
          text: '取消',
          color: '#8C8C8C'
        },
        {
          text: '确认恢复',
          color: '#1890FF'
        }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.restoreBackup(backupName);
      }
    }).catch((error: Error) => {
      console.error('对话框错误:', error);
    });
  }

  /**
   * 恢复备份
   */
  private async restoreBackup(backupName: string) {
    try {
      this.loading = true;
      const context = getContext(this) as common.UIAbilityContext;
      const backupPath = `${context.filesDir}/backup/${backupName}`;
      
      // 恢复备份并获取导入结果
      const result = await this.dataSyncService.restoreBackup(backupPath);
      await this.loadData(); // 刷新数据
      
      // 显示详细的导入结果
      this.showImportResultDialog(result);
      
    } catch (error) {
      console.error('恢复备份失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '数据恢复失败',
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 导出备份文件到外部（使用文件Picker，无需权限）
   */
  private async exportBackupFile(backupName: string) {
    try {
      this.loading = true;
      const context = getContext(this) as common.UIAbilityContext;
      
      // 使用Picker导出备份文件
      const savedPath = await this.dataSyncService.exportBackupToPicker(context, backupName);
      
      promptAction.showToast({
        message: '备份文件已导出',
        duration: 2000
      });
    } catch (error) {
      console.error('导出备份失败:', JSON.stringify(error));
      const errorMsg = error instanceof Error ? error.message : '导出备份失败';
      
      // 如果用户取消选择，不显示错误
      if (!errorMsg.includes('取消')) {
        promptAction.showToast({
          message: errorMsg,
          duration: 2000
        });
      }
    } finally {
      this.loading = false;
    }
  }

  /**
   * 删除备份文件
   */
  private async deleteBackup(backupName: string) {
    try {
      this.loading = true;
      const context = getContext(this) as common.UIAbilityContext;
      const backupPath = `${context.filesDir}/backup/${backupName}`;
      await fileIo.unlink(backupPath);
      await this.loadData(); // 刷新列表
      
      promptAction.showToast({
        message: '备份文件删除成功',
        duration: 2000
      });
    } catch (error) {
      console.error('删除备份失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '删除备份失败',
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 导入数据（使用文件Picker，无需权限）
   */
  private async importData() {
    try {
      this.loading = true;
      
      // 使用文件Picker选择文件导入并获取导入结果
      const result = await this.dataSyncService.importBackupFromPicker();
      
      // 刷新数据
      await this.loadData();
      
      // 显示详细的导入结果
      this.showImportResultDialog(result);
      
      this.loading = false;
    } catch (error) {
      console.error('导入数据失败:', JSON.stringify(error));
      const errorMsg = error instanceof Error ? error.message : '数据导入失败';
      
      // 如果用户取消选择，不显示错误
      if (!errorMsg.includes('取消')) {
        // 显示详细的错误对话框
        this.showImportErrorDialog(errorMsg);
      }
      
      this.loading = false;
    }
  }

  /**
   * 从文件导入数据
   */
  private async importFromFile(fileName: string) {
    try {
      this.loading = true;
      this.showExportListDialog = false;
      
      const exportDir = await this.getPublicDocumentsPath();
      const filePath = `${exportDir}/${fileName}`;
      
      // 读取文件
      const file = await fileIo.open(filePath, fileIo.OpenMode.READ_ONLY);
      const stat = await fileIo.stat(filePath);
      const buffer = new ArrayBuffer(stat.size);
      await fileIo.read(file.fd, buffer);
      await fileIo.close(file.fd);
      
      // 解析数据
      const fileBytes = new Uint8Array(buffer);
      const decoder = new util.TextDecoder();
      const fileContent = decoder.decode(fileBytes);
      
      // 判断文件类型
      if (fileName.endsWith('.json')) {
        const importData = JSON.parse(fileContent) as ExportData;
        const result = await this.dataSyncService.importAllData(importData);
        
        // 显示详细的导入结果
        this.showImportResultDialog(result);
      } else {
        promptAction.showToast({
          message: '暂不支持该文件格式',
          duration: 2000
        });
      }
      
      await this.loadData(); // 刷新数据
    } catch (error) {
      console.error('从文件导入失败:', JSON.stringify(error));
      promptAction.showToast({
        message: `导入失败: ${error}`,
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 显示导入错误对话框
   */
  private showImportErrorDialog(errorMsg: string) {
    let title = '❌ 导入失败';
    let message = `导入过程中出现错误：\n\n`;
    
    // 根据错误信息提供具体的解决方案
    if (errorMsg.includes('JSON格式错误') || errorMsg.includes('无法解析')) {
      message += `⚠️ 错误类型：文件格式错误\n\n`;
      message += `📋 错误详情：\n${errorMsg}\n\n`;
      message += `💡 可能原因：\n`;
      message += `• 选择的不是有效的JSON备份文件\n`;
      message += `• 文件内容已损坏\n`;
      message += `• 文件不是本应用导出的备份\n\n`;
      message += `🔧 建议操作：\n`;
      message += `• 确认选择的是 .json 格式的备份文件\n`;
      message += `• 尝试使用应用内创建的备份文件\n`;
      message += `• 重新导出备份后再试`;
    } else if (errorMsg.includes('数据格式不正确')) {
      message += `⚠️ 错误类型：数据验证失败\n\n`;
      message += `📋 错误详情：\n${errorMsg}\n\n`;
      message += `💡 可能原因：\n`;
      message += `• 备份文件版本不兼容\n`;
      message += `• 缺少必要的数据字段\n`;
      message += `• 数据结构不完整\n\n`;
      message += `🔧 建议操作：\n`;
      message += `• 检查备份文件是否完整\n`;
      message += `• 使用应用内"备份管理"创建的备份`;
    } else if (errorMsg.includes('文件处理失败')) {
      message += `⚠️ 错误类型：文件读取错误\n\n`;
      message += `📋 错误详情：\n${errorMsg}\n\n`;
      message += `💡 可能原因：\n`;
      message += `• 文件权限问题\n`;
      message += `• 文件已被删除或移动\n`;
      message += `• 存储空间不足\n\n`;
      message += `🔧 建议操作：\n`;
      message += `• 检查文件是否存在\n`;
      message += `• 确保有足够的存储空间\n`;
      message += `• 尝试将文件复制到其他位置后再导入`;
    } else {
      message += `📋 错误详情：\n${errorMsg}\n\n`;
      message += `🔧 建议操作：\n`;
      message += `• 查看应用日志获取详细信息\n`;
      message += `• 尝试使用应用内备份恢复\n`;
      message += `• 联系技术支持`;
    }
    
    promptAction.showDialog({
      title: title,
      message: message,
      buttons: [
        {
          text: '我知道了',
          color: '#FF4D4F'
        }
      ]
    }).catch((error: Error) => {
      console.error('对话框错误:', error);
    });
  }

  /**
   * 显示导入结果对话框
   */
  private showImportResultDialog(result: ImportResult) {
    const hasFailures = result.failedPersons > 0 || result.failedRecords > 0;
    const hasSuccess = result.successPersons > 0 || result.successRecords > 0;
    const hasSkipped = (result.skippedPersons || 0) > 0 || (result.skippedRecords || 0) > 0;
    const hasUpdated = (result.updatedPersons || 0) > 0 || (result.updatedRecords || 0) > 0;
    
    let title = '✅ 导入成功';
    if (hasFailures && hasSuccess) {
      title = '⚠️ 导入完成（部分数据已跳过）';
    } else if (hasFailures && !hasSuccess) {
      title = '❌ 导入失败';
    }
    
    let message = `📊 导入统计：\n\n`;
    
    // 人物数据详情
    message += `👥 人物数据：\n`;
    message += `• 应导入：${result.totalPersons} 个\n`;
    message += `• 新增：${result.successPersons} 个\n`;
    if (result.failedPersons > 0) {
      message += `• 失败：${result.failedPersons} 个\n`;
    }
    if ((result.skippedPersons || 0) > 0) {
      message += `• 跳过：${result.skippedPersons} 个\n`;
    }
    if ((result.updatedPersons || 0) > 0) {
      message += `• 更新：${result.updatedPersons} 个\n`;
    }
    
    // 记录数据详情
    message += `\n📝 记录数据：\n`;
    message += `• 应导入：${result.totalRecords} 条\n`;
    message += `• 新增：${result.successRecords} 条\n`;
    if (result.failedRecords > 0) {
      message += `• 失败：${result.failedRecords} 条\n`;
    }
    if ((result.skippedRecords || 0) > 0) {
      message += `• 跳过：${result.skippedRecords} 条\n`;
    }
    if ((result.updatedRecords || 0) > 0) {
      message += `• 更新：${result.updatedRecords} 条\n`;
    }
    
    // 根据情况添加说明
    if (hasSkipped) {
      message += `\n💡 跳过说明：\n已存在的数据会被自动跳过，避免重复导入`;
    }
    
    // 如果记录导入失败，提示查看日志
    if (result.totalRecords > 0 && result.successRecords === 0) {
      message += `\n\n⚠️ 重要提示：\n`;
      message += `所有记录都导入失败！\n`;
      message += `请在 DevEco Studio 的日志中搜索 "✗" 查看详细错误信息`;
    }
    
    if (hasSuccess) {
      message += `\n\n📱 温馨提示：\n点击"返回首页"可查看更新后的统计数据`;
    }
    
    promptAction.showDialog({
      title: title,
      message: message,
      buttons: [
        {
          text: '留在此处',
          color: '#8C8C8C'
        },
        {
          text: '返回首页',
          color: hasFailures ? '#FA8C16' : '#1890FF'
        }
      ]
    }).then((dialogResult) => {
      if (dialogResult.index === 1) {
        // 点击"返回首页"按钮
        console.info('用户选择返回首页，新导入数据统计：', 
          `人物${result.successPersons}个，记录${result.successRecords}条`);
        router.back();
      }
    }).catch((error: Error) => {
      console.error('对话框错误:', error);
    });
  }

  /**
   * 删除导出文件
   */
  private async deleteExportFile(fileName: string) {
    try {
      this.loading = true;
      const exportDir = await this.getPublicDocumentsPath();
      const filePath = `${exportDir}/${fileName}`;
      
      await fileIo.unlink(filePath);
      await this.loadData(); // 刷新列表
      
      promptAction.showToast({
        message: '文件删除成功',
        duration: 2000
      });
    } catch (error) {
      console.error('删除文件失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '删除文件失败',
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 导出数据（使用文件Picker，无需权限）
   */
  private async exportData(format: 'json' | 'csv' | 'excel') {
    try {
      this.loading = true;
      
      const context = getContext(this) as common.UIAbilityContext;
      let exportPath: string;
      let fileName: string;
      
      switch (format) {
        case 'json':
          const data = await this.dataSyncService.exportAllData();
          const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
          fileName = `wanglaiji_export_${timestamp}.json`;
          
          // 使用公共文档目录（异步方法）
          const exportDir = await this.getPublicDocumentsPath();
          exportPath = `${exportDir}/${fileName}`;
          
          // 写入文件
          console.info('准备写入文件:', exportPath);
          const file = await fileIo.open(exportPath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE);
          const encoder = new util.TextEncoder();
          const jsonContent = JSON.stringify(data, null, 2);
          const jsonBytes = encoder.encodeInto(jsonContent);
          await fileIo.write(file.fd, jsonBytes.buffer);
          await fileIo.close(file.fd);
          
          console.info('JSON导出完成:', exportPath);
          break;
        case 'csv':
          exportPath = await this.dataSyncService.exportToCSV(context);
          fileName = exportPath.substring(exportPath.lastIndexOf('/') + 1);
          break;
        case 'excel':
          exportPath = await this.dataSyncService.exportToExcel(context);
          fileName = exportPath.substring(exportPath.lastIndexOf('/') + 1);
          break;
      }
      
      await this.loadData(); // 刷新统计
      
      // 显示成功提示，包含文件名和访问提示
      this.showExportSuccessDialog(fileName);
      
    } catch (error) {
      console.error('导出数据失败:', JSON.stringify(error));
      promptAction.showToast({
        message: `数据导出失败: ${error}`,
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 显示导出成功对话框
   */
  private async showExportSuccessDialog(fileName: string) {
    try {
      // 获取导出的数据统计
      const exportData = await this.dataSyncService.exportAllData();
      const personCount = exportData.persons.length;
      const recordCount = exportData.records.length;
      
      promptAction.showDialog({
        title: '✅ 导出成功',
        message: `文件已保存：${fileName}\n\n📊 导出数据统计：\n• 人物数量：${personCount} 个\n• 记录数量：${recordCount} 条\n• 总金额：¥${exportData.metadata.totalAmount}\n\n📁 访问方式：\n1. 打开"文件管理"\n2. 进入"内部存储"\n3. 找到应用数据目录\n4. 进入 Documents/wanglaiji_exports 文件夹`,
        buttons: [
          {
            text: '知道了',
            color: '#1890FF'
          }
        ]
      });
    } catch (error) {
      console.error('获取导出统计失败:', error);
      promptAction.showDialog({
        title: '导出成功',
        message: `文件已保存：${fileName}\n\n您可以通过以下方式访问导出文件：\n1. 打开"文件管理"\n2. 进入"内部存储"\n3. 找到应用数据目录\n4. 进入 Documents/wanglaiji_exports 文件夹`,
        buttons: [
          {
            text: '知道了',
            color: '#1890FF'
          }
        ]
      });
    }
  }

  /**
   * 显示清理数据确认对话框
   */
  private showCleanupConfirmDialog() {
    promptAction.showDialog({
      title: '⚠️ 危险操作',
      message: '您即将清空所有数据库数据！\n\n将会删除：\n• 所有人物数据\n• 所有往来记录\n\n不会删除：\n• 已导出的文件\n• 备份文件\n\n此操作不可恢复，建议先导出备份！\n\n确定要继续吗？',
      buttons: [
        {
          text: '取消',
          color: '#8C8C8C'
        },
        {
          text: '确认清空',
          color: '#FF4D4F'
        }
      ]
    }).then((result) => {
      if (result.index === 1) {
        // 用户确认清空，显示第二次确认
        this.showSecondCleanupConfirmDialog();
      }
    }).catch((error: Error) => {
      console.error('对话框错误:', error);
    });
  }

  /**
   * 显示第二次确认对话框
   */
  private showSecondCleanupConfirmDialog() {
    promptAction.showDialog({
      title: '⚠️ 最后确认',
      message: '请再次确认：\n\n您真的要清空所有数据吗？\n\n这将删除所有人物和往来记录！\n\n此操作无法撤销！',
      buttons: [
        {
          text: '我再想想',
          color: '#8C8C8C'
        },
        {
          text: '确定清空',
          color: '#FF4D4F'
        }
      ]
    }).then((result) => {
      if (result.index === 1) {
        // 用户二次确认，执行清空操作
        this.executeCleanup();
      }
    }).catch((error: Error) => {
      console.error('对话框错误:', error);
    });
  }

  /**
   * 执行清理数据操作
   */
  private async executeCleanup() {
    try {
      this.loading = true;
      
      // 执行清理
      const result = await this.dataSyncService.cleanupAllDatabaseData();
      
      // 刷新统计
      await this.loadData();
      
      // 显示清理结果
      this.showCleanupResultDialog(result);
      
    } catch (error) {
      console.error('清理数据失败:', JSON.stringify(error));
      promptAction.showToast({
        message: `清理失败: ${error}`,
        duration: 2000
      });
    } finally {
      this.loading = false;
    }
  }

  /**
   * 显示清理结果对话框
   */
  private async showCleanupResultDialog(result: CleanupResult) {
    try {
      // 再次验证数据库是否为空
      const dataService = this.appInitService.getDataService();
      const remainingPersons = await dataService.getAllPersons();
      const remainingRecords = await dataService.getAllRecords();
      
      let title = '✅ 清理完成';
      let message = `已成功清空数据库：\n\n📊 清理统计：\n• 删除人物：${result.deletedPersons} 个\n• 删除记录：${result.deletedRecords} 条\n\n`;
      
      // 显示清理后的验证结果
      if (remainingPersons.length === 0 && remainingRecords.length === 0) {
        message += `✅ 验证结果：\n• 数据库已完全清空\n• 可以安全导入新数据\n\n`;
      } else {
        title = '⚠️ 清理不完整';
        message += `⚠️ 验证结果：\n• 仍有 ${remainingPersons.length} 个人物\n• 仍有 ${remainingRecords.length} 条记录\n建议重新清理！\n\n`;
      }
      
      message += `💾 保留数据：\n• 导出文件：已保留\n• 备份文件：已保留\n\n📱 温馨提示：\n点击"返回首页"可查看清空后的状态`;
      
      promptAction.showDialog({
        title: title,
        message: message,
        buttons: [
          {
            text: '留在此处',
            color: '#8C8C8C'
          },
          {
            text: '返回首页',
            color: '#1890FF'
          }
        ]
      }).then((dialogResult) => {
        if (dialogResult.index === 1) {
          console.info('数据已清空，返回首页');
          router.back();
        }
      }).catch((error: Error) => {
        console.error('对话框错误:', error);
      });
    } catch (error) {
      console.error('验证清理结果失败:', error);
      // 如果验证失败，仍然显示基本的清理结果
      promptAction.showDialog({
        title: '✅ 清理完成',
        message: `已成功清空数据库：\n\n📊 清理统计：\n• 删除人物：${result.deletedPersons} 个\n• 删除记录：${result.deletedRecords} 条\n\n💾 保留数据：\n• 导出文件：已保留\n• 备份文件：已保留`,
        buttons: [
          {
            text: '返回首页',
            color: '#1890FF'
          }
        ]
      }).then((dialogResult) => {
        router.back();
      }).catch((error: Error) => {
        console.error('对话框错误:', error);
      });
    }
  }

  /**
   * 格式化文件大小
   */
  private formatFileSize(bytes: number): string {
    if (bytes === 0) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      if (this.loading) {
        this.buildLoadingView()
      } else {
        Scroll() {
          Column() {
            // 存储统计
            this.buildStorageStats()

            // 备份管理
            this.buildBackupSection()

            // 数据导出
            this.buildExportSection()

            // 数据清理
            this.buildCleanupSection()
          }
          .padding({ left: 16, right: 16, top: 16, bottom: 24 })
        }
        .layoutWeight(1)
        .backgroundColor('#F8F9FA')
      }

      // 导出文件列表对话框
      if (this.showExportListDialog) {
        this.buildExportListDialog()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建顶部导航栏 - 使用动态主题颜色
   */
  @Builder
  buildHeader() {
    Row() {
      Row() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .fillColor('#FFFFFF')
          .onClick(() => {
            router.back();
          })

        Text('数据管理')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ left: 12 })
      }
      .alignItems(VerticalAlign.Center)

      Blank()
    }
    .width('100%')
    .height(64)
    .padding({ left: 20, right: 20, top: 8, bottom: 8 })
    .backgroundColor(ThemeConstants.getPrimaryColor())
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
      Column() {
        LoadingProgress()
          .width(40)
          .height(40)
          .color('#1890FF')
        
        Text('加载中...')
          .fontSize(16)
          .margin({ top: 16 })
          .fontColor('#666666')
      }
      .padding(32)
      .backgroundColor('#FFFFFF')
      .borderRadius(12)
      .shadow({
        radius: 8,
        color: 'rgba(0, 0, 0, 0.06)',
        offsetX: 0,
        offsetY: 2
      })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FA')
  }

  /**
   * 构建存储统计
   */
  @Builder
  buildStorageStats() {
    Column() {
      if (!this.storageStats) {
        Column() {
          Image($r('app.media.ic_empty'))
            .width(48)
            .height(48)
            .fillColor('#D9D9D9')
            .margin({ bottom: 12 })
          
          Text('暂无数据')
            .fontSize(16)
            .fontColor('#999999')
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .height(120)
        .justifyContent(FlexAlign.Center)
      } else {
        Row() {
          Text('📊')
            .fontSize(20)
            .margin({ right: 8 })
          
          Text('存储统计')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#262626')
        }
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 20 })

        Row() {
          // 备份文件统计
          Column() {
            Text('备份文件')
              .fontSize(13)
              .fontColor('#8C8C8C')
              .margin({ bottom: 8 })
            Text(this.formatFileSize(this.storageStats.backupSize))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1890FF')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding(16)
          .backgroundColor('#F0F8FF')
          .borderRadius(8)
          .margin({ right: 8 })

          // 导出文件统计
          Column() {
            Text('导出文件')
              .fontSize(13)
              .fontColor('#8C8C8C')
              .margin({ bottom: 8 })
            Text(this.formatFileSize(this.storageStats.exportSize))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#52C41A')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding(16)
          .backgroundColor('#F6FFED')
          .borderRadius(8)
          .margin({ right: 8 })

          // 总大小统计
          Column() {
            Text('总大小')
              .fontSize(13)
              .fontColor('#8C8C8C')
              .margin({ bottom: 8 })
            Text(this.formatFileSize(this.storageStats.totalSize))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#722ED1')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding(16)
          .backgroundColor('#F9F0FF')
          .borderRadius(8)
        }
        .width('100%')
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建备份管理区域
   */
  @Builder
  buildBackupSection() {
    Column() {
      Row() {
        Text('💾')
          .fontSize(20)
          .margin({ right: 8 })
        
        Text('备份管理')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')

        Blank()

        Button('创建备份')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#1890FF')
          .borderRadius(6)
          .height(36)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            this.createBackup();
          })
      }
      .width('100%')
      .margin({ bottom: 20 })

      if (this.backupList.length === 0) {
        Column() {
          Image($r('app.media.ic_empty'))
            .width(40)
            .height(40)
            .fillColor('#D9D9D9')
            .margin({ bottom: 8 })
          
          Text('暂无备份文件')
            .fontSize(14)
            .fontColor('#8C8C8C')
        }
        .alignSelf(ItemAlign.Center)
        .height(80)
        .justifyContent(FlexAlign.Center)
      } else {
        Column() {
          ForEach(this.backupList.slice(0, 5), (backup: string, index: number) => {
            Row() {
              Row() {
                Text('📁')
                  .fontSize(16)
                  .margin({ right: 8 })

                Text(backup)
                  .fontSize(14)
                  .fontColor('#262626')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(VerticalAlign.Center)

              Row() {
                Button('恢复')
                  .fontSize(12)
                  .fontColor('#1890FF')
                  .backgroundColor('#F0F8FF')
                  .borderRadius(4)
                  .height(28)
                  .padding({ left: 10, right: 10 })
                  .onClick(() => {
                    this.showRestoreConfirmDialog(backup);
                  })

                Button('导出')
                  .fontSize(12)
                  .fontColor('#52C41A')
                  .backgroundColor('#F6FFED')
                  .borderRadius(4)
                  .height(28)
                  .padding({ left: 10, right: 10 })
                  .margin({ left: 6 })
                  .onClick(() => {
                    this.exportBackupFile(backup);
                  })

                Button('删除')
                  .fontSize(12)
                  .fontColor('#FF4D4F')
                  .backgroundColor('#FFF2F0')
                  .borderRadius(4)
                  .height(28)
                  .padding({ left: 10, right: 10 })
                  .margin({ left: 6 })
                  .onClick(() => {
                    this.deleteBackup(backup);
                  })
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#FAFAFA')
            .borderRadius(8)
            .margin({ bottom: 8 })
            .alignItems(VerticalAlign.Center)
            .border({
              width: 1,
              color: '#F0F0F0'
            })
          })
        }
        .width('100%')
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建导出区域
   */
  @Builder
  buildExportSection() {
    Column() {
      Row() {
        Text('📤')
          .fontSize(20)
          .margin({ right: 8 })
        
        Text('数据导出')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')

        Blank()

        // 查看已导出文件按钮
        Text(`已有${this.exportList.length}个文件`)
          .fontSize(12)
          .fontColor('#8C8C8C')
          .margin({ right: 8 })
        
        Button('查看')
          .fontSize(12)
          .fontColor('#1890FF')
          .backgroundColor('#F0F8FF')
          .borderRadius(6)
          .height(28)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            this.showExportListDialog = true;
          })
      }
      .width('100%')
      .margin({ bottom: 20 })

      Row() {
        Button('JSON格式')
          .fontSize(14)
          .fontColor('#1890FF')
          .backgroundColor('#F0F8FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => {
            this.exportData('json');
          })

        Button('CSV格式')
          .fontSize(14)
          .fontColor('#52C41A')
          .backgroundColor('#F6FFED')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .margin({ left: 8 })
          .onClick(() => {
            this.exportData('csv');
          })

        Button('Excel格式')
          .fontSize(14)
          .fontColor('#722ED1')
          .backgroundColor('#F9F0FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .margin({ left: 8 })
          .onClick(() => {
            this.exportData('excel');
          })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 数据导入区域
      Row() {
        Text('📥')
          .fontSize(16)
          .margin({ right: 8 })
        
        Text('数据导入')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')
      }
      .alignSelf(ItemAlign.Start)
      .margin({ bottom: 12 })

      Button('选择文件导入')
        .fontSize(16)
        .fontColor('#FFFFFF')
        .backgroundColor('#1890FF')
        .borderRadius(8)
        .width('100%')
        .height(48)
        .onClick(() => {
          this.importData();
        })
      .width('100%')
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .margin({ bottom: 16 })
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建清理区域
   */
  @Builder
  buildCleanupSection() {
    Column() {
      Row() {
        Text('🗑️')
          .fontSize(20)
          .margin({ right: 8 })
        
        Text('数据清理')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#262626')
      }
      .alignSelf(ItemAlign.Start)
      .margin({ bottom: 16 })

      Column() {
        Row() {
          Text('⚠️')
            .fontSize(16)
            .margin({ right: 8 })
            .fontColor('#FA8C16')
          
          Text('危险操作：清空所有数据库数据')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF4D4F')
        }
        .alignSelf(ItemAlign.Start)
        .margin({ bottom: 8 })

        Text('将删除所有人物和往来记录，但不会删除已导出的文件和备份文件。建议在清空前先导出备份！')
          .fontSize(13)
          .fontColor('#8C8C8C')
          .lineHeight(20)
      }
      .alignSelf(ItemAlign.Start)
      .width('100%')
      .margin({ bottom: 20 })

      Button('清空所有数据')
        .fontSize(16)
        .fontColor('#FFFFFF')
        .backgroundColor('#FF4D4F')
        .borderRadius(8)
        .width('100%')
        .height(48)
        .onClick(() => {
          this.showCleanupConfirmDialog();
        })
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .padding(20)
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.06)',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 构建导出文件列表对话框
   */
  @Builder
  buildExportListDialog() {
    Stack() {
      // 遮罩层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0, 0, 0, 0.5)')
        .onClick(() => {
          this.showExportListDialog = false;
        })

      // 对话框内容
      Column() {
        // 标题
        Row() {
          Text('选择导入文件')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#262626')

          Blank()

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor('#262626')
            .rotate({ angle: 90 })
            .onClick(() => {
              this.showExportListDialog = false;
            })
        }
        .width('100%')
        .padding(20)
        .borderRadius({ topLeft: 16, topRight: 16 })
        .backgroundColor('#FFFFFF')

        // 文件列表
        Scroll() {
          Column() {
            if (this.exportList.length === 0) {
              Column() {
                Image($r('app.media.ic_empty'))
                  .width(48)
                  .height(48)
                  .fillColor('#D9D9D9')
                  .margin({ bottom: 12 })
                
                Text('暂无导出文件')
                  .fontSize(16)
                  .fontColor('#999999')
              }
              .width('100%')
              .height(200)
              .justifyContent(FlexAlign.Center)
            } else {
              ForEach(this.exportList, (fileName: string, index: number) => {
                Row() {
                  Column() {
                    Row() {
                      Text(this.getFileIcon(fileName))
                        .fontSize(20)
                        .margin({ right: 8 })

                      Text(fileName)
                        .fontSize(14)
                        .fontColor('#262626')
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .layoutWeight(1)
                    }
                    .width('100%')

                    Text(this.getFileTypeDescription(fileName))
                      .fontSize(12)
                      .fontColor('#8C8C8C')
                      .margin({ top: 4 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  Row() {
                    Button('导入')
                      .fontSize(12)
                      .fontColor('#FFFFFF')
                      .backgroundColor('#1890FF')
                      .borderRadius(6)
                      .height(32)
                      .padding({ left: 12, right: 12 })
                      .onClick(() => {
                        this.importFromFile(fileName);
                      })

                    Button('删除')
                      .fontSize(12)
                      .fontColor('#FF4D4F')
                      .backgroundColor('#FFF2F0')
                      .borderRadius(6)
                      .height(32)
                      .padding({ left: 12, right: 12 })
                      .margin({ left: 8 })
                      .onClick(() => {
                        this.deleteExportFile(fileName);
                      })
                  }
                }
                .width('100%')
                .padding(16)
                .backgroundColor(index % 2 === 0 ? '#FAFAFA' : '#FFFFFF')
                .borderRadius(8)
                .margin({ bottom: 8 })
                .alignItems(VerticalAlign.Center)
              })
            }
          }
          .padding(20)
        }
        .layoutWeight(1)
        .backgroundColor('#F8F9FA')

        // 底部按钮
        Row() {
          Button('关闭')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .backgroundColor('#8C8C8C')
            .borderRadius(8)
            .width('100%')
            .height(48)
            .onClick(() => {
              this.showExportListDialog = false;
            })
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#FFFFFF')
        .borderRadius({ bottomLeft: 16, bottomRight: 16 })
      }
      .width('90%')
      .height('70%')
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .shadow({
        radius: 24,
        color: 'rgba(0, 0, 0, 0.15)',
        offsetX: 0,
        offsetY: 4
      })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .alignContent(Alignment.Center)
  }

  /**
   * 获取文件图标
   */
  private getFileIcon(fileName: string): string {
    if (fileName.endsWith('.json')) {
      return '📄';
    } else if (fileName.endsWith('.csv')) {
      return '📊';
    } else if (fileName.endsWith('.xlsx') || fileName.endsWith('.xls')) {
      return '📗';
    }
    return '📁';
  }

  /**
   * 获取文件类型描述
   */
  private getFileTypeDescription(fileName: string): string {
    if (fileName.endsWith('.json')) {
      return 'JSON格式 - 完整数据导出';
    } else if (fileName.endsWith('.csv')) {
      return 'CSV格式 - 表格数据';
    } else if (fileName.endsWith('.xlsx') || fileName.endsWith('.xls')) {
      return 'Excel格式 - 电子表格';
    }
    return '未知格式';
  }
}
