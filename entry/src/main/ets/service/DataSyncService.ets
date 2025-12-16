/**
 * 数据同步服务
 * 负责数据备份、恢复、导入导出和云端同步
 */

import { DataService } from './DataService';
import { HumanRecord, Person, AppSettings } from '../model/DataModels';
import { StorageStats, StorageStatsImpl } from '../model/StorageStatsImpl';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';

/**
 * 导出数据结构
 */
export interface ExportData {
  version: string;
  exportTime: string;
  persons: Person[];
  records: HumanRecord[];
  metadata: ExportMetadata;
}

export interface ExportMetadata {
  personCount: number;
  recordCount: number;
  totalAmount: number;
}

/**
 * 导入结果
 */
export interface ImportResult {
  successPersons: number;
  failedPersons: number;
  successRecords: number;
  failedRecords: number;
  totalPersons: number;
  totalRecords: number;
  skippedPersons?: number;  // 跳过的人物数量
  skippedRecords?: number;   // 跳过的记录数量
  updatedPersons?: number;   // 更新的人物数量
  updatedRecords?: number;   // 更新的记录数量
}

/**
 * 导入模式
 */
export enum ImportMode {
  SKIP = 'skip',      // 跳过已存在的数据
  REPLACE = 'replace', // 替换已存在的数据
  MERGE = 'merge'      // 合并数据（先清空再导入）
}

/**
 * 清理结果
 */
export interface CleanupResult {
  deletedPersons: number;
  deletedRecords: number;
}


/**
 * 数据同步服务类
 */
export class DataSyncService {
  private static instance: DataSyncService;
  private dataService: DataService;
  private readonly BACKUP_DIR = 'backup';
  private readonly EXPORT_DIR = 'export';
  private readonly ENCRYPTION_KEY = 'lelv_human_relations_key_2024_32bytes!';

  private constructor() {
    this.dataService = DataService.getInstance();
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): DataSyncService {
    if (!DataSyncService.instance) {
      DataSyncService.instance = new DataSyncService();
    }
    return DataSyncService.instance;
  }

  /**
   * 初始化同步服务
   */
  public async init(context?: common.UIAbilityContext): Promise<void> {
    try {
      // 创建必要的目录
      await this.createDirectories(context);
      console.info('数据同步服务初始化完成');
    } catch (error) {
      console.error('数据同步服务初始化失败:', JSON.stringify(error));
      throw new Error('数据同步服务初始化失败');
    }
  }

  /**
   * 创建必要目录
   */
  private async createDirectories(context?: common.UIAbilityContext): Promise<void> {
    try {
      if (!context) {
        console.warn('未提供上下文，跳过目录创建');
        return;
      }
      
      const filesDir = context.filesDir;
      console.info('应用文件目录:', filesDir);
      
      // 创建备份目录
      const backupPath = `${filesDir}/${this.BACKUP_DIR}`;
      console.info('检查备份目录:', backupPath);
      try {
        // 检查目录是否存在
        const backupStat = await fileIo.stat(backupPath);
        if (backupStat.isDirectory()) {
          console.info('备份目录已存在');
        }
      } catch (error) {
        // 目录不存在，创建它
        console.info('创建备份目录:', backupPath);
        try {
          await fileIo.mkdir(backupPath, true);
          console.info('备份目录创建成功');
        } catch (mkdirError) {
          console.error('创建备份目录失败:', JSON.stringify(mkdirError));
          throw new Error('创建备份目录失败');
        }
      }
      
      // 创建导出目录
      const exportPath = `${filesDir}/${this.EXPORT_DIR}`;
      console.info('检查导出目录:', exportPath);
      try {
        // 检查目录是否存在
        const exportStat = await fileIo.stat(exportPath);
        if (exportStat.isDirectory()) {
          console.info('导出目录已存在');
        }
      } catch (error) {
        // 目录不存在，创建它
        console.info('创建导出目录:', exportPath);
        try {
          await fileIo.mkdir(exportPath, true);
          console.info('导出目录创建成功');
        } catch (mkdirError) {
          console.error('创建导出目录失败:', JSON.stringify(mkdirError));
          throw new Error('创建导出目录失败');
        }
      }
    } catch (error) {
      console.error('创建目录失败:', JSON.stringify(error));
      throw new Error('创建目录失败');
    }
  }

  // ==================== 数据加密 ====================

  /**
   * 加密数据
   */
  private async encryptData(data: string): Promise<Uint8Array> {
    try {
      const key = await this.generateKey();
      const cipher = cryptoFramework.createCipher('AES256|GCM|PKCS7');
      await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, null);
      
      const input = new util.TextEncoder().encodeInto(data);
      const dataBlob: cryptoFramework.DataBlob = { data: input };
      const encrypted = await cipher.doFinal(dataBlob);
      
      return encrypted.data;
    } catch (error) {
      console.error('数据加密失败:', JSON.stringify(error));
      throw new Error('数据加密失败');
    }
  }

  /**
   * 解密数据
   */
  private async decryptData(encryptedData: Uint8Array): Promise<string> {
    try {
      const key = await this.generateKey();
      const cipher = cryptoFramework.createCipher('AES256|GCM|PKCS7');
      await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, null);
      
      const dataBlob: cryptoFramework.DataBlob = { data: encryptedData };
      const decrypted = await cipher.doFinal(dataBlob);
      return new util.TextDecoder().decode(decrypted.data);
    } catch (error) {
      console.error('数据解密失败:', JSON.stringify(error));
      throw new Error('数据解密失败');
    }
  }

  /**
   * 生成加密密钥
   */
  private async generateKey(): Promise<cryptoFramework.SymKey> {
    try {
      const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
      
      // 使用固定的32字节密钥
      const keyBytes = new Uint8Array(32);
      const keyString = this.ENCRYPTION_KEY;
      const encoder = new util.TextEncoder();
      const encodedKey = encoder.encodeInto(keyString);
      
      // 将字符串密钥复制到32字节数组中，不足的部分用0填充
      for (let i = 0; i < 32; i++) {
        keyBytes[i] = i < encodedKey.length ? encodedKey[i] : 0;
      }
      
      const keyBlob: cryptoFramework.DataBlob = { 
        data: keyBytes
      };
      return await keyGenerator.convertKey(keyBlob);
    } catch (error) {
      console.error('生成密钥失败:', JSON.stringify(error));
      throw new Error('生成密钥失败');
    }
  }

  // ==================== 数据备份 ====================

  /**
   * 创建数据备份
   */
  public async createBackup(context?: common.UIAbilityContext): Promise<string> {
    try {
      if (!context) {
        throw new Error('缺少应用上下文');
      }
      
      const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
      const backupFileName = `backup_${timestamp}.json`;
      const backupPath = `${context.filesDir}/${this.BACKUP_DIR}/${backupFileName}`;

      // 获取所有数据
      const backupData = await this.exportAllData();
      
      // 暂时使用明文备份，避免加密问题
      const backupContent = JSON.stringify(backupData, null, 2);
      const encoder = new util.TextEncoder();
      const backupBytes = encoder.encodeInto(backupContent);
      
      // 写入备份文件
      const file = await fileIo.open(backupPath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE);
      await fileIo.write(file.fd, backupBytes.buffer);
      await fileIo.close(file.fd);

      console.info(`数据备份完成: ${backupPath}`);
      return backupPath;
    } catch (error) {
      console.error('创建备份失败:', JSON.stringify(error));
      throw new Error('创建备份失败');
    }
  }

  /**
   * 恢复数据备份（使用合并模式：先清空再导入）
   */
  public async restoreBackup(backupPath: string, mode: ImportMode = ImportMode.MERGE): Promise<ImportResult> {
    try {
      // 读取备份文件
      const file = await fileIo.open(backupPath, fileIo.OpenMode.READ_ONLY);
      const stat = await fileIo.stat(backupPath);
      const buffer = new ArrayBuffer(stat.size);
      await fileIo.read(file.fd, buffer);
      await fileIo.close(file.fd);

      // 解析备份数据
      const backupBytes = new Uint8Array(buffer);
      const decoder = new util.TextDecoder();
      const backupContent = decoder.decode(backupBytes);
      const backupData: ExportData = JSON.parse(backupContent);
      
      console.info(`开始恢复备份，包含 ${backupData.persons?.length || 0} 个人物和 ${backupData.records?.length || 0} 条记录`);
      console.info(`恢复模式: ${mode}`);
      
      // 恢复数据并返回导入结果（默认使用MERGE模式，先清空再导入）
      const result = await this.importAllData(backupData, mode);
      
      console.info('数据恢复完成:', result);
      return result;
    } catch (error) {
      console.error('恢复备份失败:', JSON.stringify(error));
      throw new Error('恢复备份失败');
    }
  }

  /**
   * 从外部文件导入备份（使用文件Picker，无需权限）
   * 默认使用合并模式：先清空现有数据，再导入备份数据
   */
  public async importBackupFromPicker(mode: ImportMode = ImportMode.MERGE): Promise<ImportResult> {
    try {
      // 使用文件Picker选择文件
      console.info('开始选择备份文件...');
      const documentSelectOptions = new picker.DocumentSelectOptions();
      documentSelectOptions.maxSelectNumber = 1;
      const documentPicker = new picker.DocumentViewPicker();
      const documentSelectResult = await documentPicker.select(documentSelectOptions);
      
      if (documentSelectResult && documentSelectResult.length > 0) {
        const selectedUri = documentSelectResult[0];
        console.info(`选择的备份文件: ${selectedUri}`);
        
        try {
          // 读取选中的文件
          console.info('正在读取文件...');
          const file = await fileIo.open(selectedUri, fileIo.OpenMode.READ_ONLY);
          const stat = await fileIo.stat(selectedUri);
          console.info(`文件大小: ${stat.size} 字节`);
          
          const buffer = new ArrayBuffer(stat.size);
          await fileIo.read(file.fd, buffer);
          await fileIo.close(file.fd);
          console.info('文件读取完成');
          
          // 解析备份数据
          console.info('正在解析JSON...');
          const backupBytes = new Uint8Array(buffer);
          const decoder = new util.TextDecoder();
          const backupContent = decoder.decode(backupBytes);
          
          // 显示文件内容的前100个字符用于调试
          console.info(`文件内容预览: ${backupContent.substring(0, 100)}...`);
          
          let backupData: ExportData;
          try {
            backupData = JSON.parse(backupContent);
            console.info('JSON解析成功');
          } catch (parseError) {
            console.error('JSON解析失败:', parseError);
            throw new Error(`JSON格式错误: ${parseError instanceof Error ? parseError.message : '无法解析JSON'}`);
          }
          
          console.info(`从外部文件导入备份，包含 ${backupData.persons?.length || 0} 个人物和 ${backupData.records?.length || 0} 条记录`);
          console.info(`导入模式: ${mode}`);
          
          // 恢复数据并返回结果（默认使用MERGE模式，先清空再导入）
          console.info('开始导入数据...');
          const result = await this.importAllData(backupData, mode);
          
          console.info('从外部文件导入备份完成:', result);
          return result;
        } catch (fileError) {
          console.error('文件处理失败:', JSON.stringify(fileError));
          if (fileError instanceof Error) {
            throw new Error(`文件处理失败: ${fileError.message}`);
          } else {
            throw new Error('文件处理失败');
          }
        }
      } else {
        throw new Error('用户取消选择');
      }
    } catch (error) {
      console.error('从外部文件导入备份失败:', JSON.stringify(error));
      // 保持原始错误信息
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('从外部文件导入备份失败');
      }
    }
  }

  /**
   * 导出备份到外部（使用文件Picker，无需权限）
   */
  public async exportBackupToPicker(context: common.UIAbilityContext, backupFileName: string): Promise<string> {
    try {
      const backupPath = `${context.filesDir}/${this.BACKUP_DIR}/${backupFileName}`;
      
      // 读取备份文件
      const file = await fileIo.open(backupPath, fileIo.OpenMode.READ_ONLY);
      const stat = await fileIo.stat(backupPath);
      const buffer = new ArrayBuffer(stat.size);
      await fileIo.read(file.fd, buffer);
      await fileIo.close(file.fd);
      
      // 使用文件Picker保存
      const documentSaveOptions = new picker.DocumentSaveOptions();
      documentSaveOptions.newFileNames = [backupFileName];
      const documentPicker = new picker.DocumentViewPicker();
      const documentSaveResult = await documentPicker.save(documentSaveOptions);
      
      if (documentSaveResult && documentSaveResult.length > 0) {
        const savedUri = documentSaveResult[0];
        
        // 写入到选择的位置
        const destFile = await fileIo.open(savedUri, fileIo.OpenMode.WRITE_ONLY);
        await fileIo.write(destFile.fd, buffer);
        await fileIo.close(destFile.fd);
        
        console.info(`备份导出到外部: ${savedUri}`);
        return savedUri;
      } else {
        throw new Error('用户取消保存');
      }
    } catch (error) {
      console.error('导出备份到外部失败:', JSON.stringify(error));
      throw new Error('导出备份到外部失败');
    }
  }

  /**
   * 获取备份列表
   */
  public async getBackupList(context?: common.UIAbilityContext): Promise<string[]> {
    try {
      if (!context) {
        console.warn('未提供上下文，返回空备份列表');
        return [];
      }
      
      const backupDir = `${context.filesDir}/${this.BACKUP_DIR}`;
      
      const backups: string[] = [];
      const files = fileIo.listFileSync(backupDir);
      
      for (const fileName of files) {
        if (fileName.endsWith('.json')) {
          backups.push(fileName);
        }
      }
      
      return backups.sort().reverse(); // 按时间倒序
    } catch (error) {
      console.error('获取备份列表失败:', JSON.stringify(error));
      return [];
    }
  }

  // ==================== 数据导出 ====================

  /**
   * 导出所有数据
   */
  public async exportAllData(): Promise<ExportData> {
    try {
      const persons = await this.dataService.getAllPersons();
      const records = await this.dataService.getAllRecords();
      
      const exportData: ExportData = {
        version: '1.0',
        exportTime: new Date().toISOString(),
        persons: persons,
        records: records,
        metadata: {
          personCount: persons.length,
          recordCount: records.length,
          totalAmount: records.reduce((sum, r) => sum + r.amount, 0)
        } as ExportMetadata
      };
      return exportData;
    } catch (error) {
      console.error('导出数据失败:', JSON.stringify(error));
      throw new Error('导出数据失败');
    }
  }

  /**
   * 获取公共导出目录
   */
  private async getPublicExportPath(context: common.UIAbilityContext): Promise<string> {
    try {
      const exportPath = `${context.cacheDir}/Documents/wanglaiji_exports`;
      
      // 确保目录存在
      try {
        await fileIo.stat(exportPath);
      } catch (error) {
        console.info('创建导出目录:', exportPath);
        await fileIo.mkdir(exportPath, true);
      }
      
      return exportPath;
    } catch (error) {
      console.error('获取导出目录失败:', JSON.stringify(error));
      throw new Error('导出失败');
    }
  }

  /**
   * 导出为Excel格式（使用文件Picker，无需权限）
   */
  public async exportToExcel(context?: common.UIAbilityContext): Promise<string> {
    try {
      if (!context) {
        throw new Error('缺少应用上下文');
      }
      
      const exportData = await this.exportAllData();
      const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
      const fileName = `wanglaiji_export_${timestamp}.csv`;

      // 生成Excel格式的CSV内容（包含多个工作表）
      const excelContent = await this.convertToExcelFormat(exportData);
      
      // 使用文件Picker保存文件（无需权限）
      try {
        const documentSaveOptions = new picker.DocumentSaveOptions();
        documentSaveOptions.newFileNames = [fileName];
        const documentPicker = new picker.DocumentViewPicker();
        const documentSaveResult = await documentPicker.save(documentSaveOptions);
        
        if (documentSaveResult && documentSaveResult.length > 0) {
          const savedUri = documentSaveResult[0];
          
          // 写入文件
          const file = await fileIo.open(savedUri, fileIo.OpenMode.WRITE_ONLY);
          const encoder = new util.TextEncoder();
          const excelData = encoder.encodeInto(excelContent);
          await fileIo.write(file.fd, excelData.buffer);
          await fileIo.close(file.fd);
          
          console.info(`Excel导出完成: ${savedUri}`);
          return savedUri;
        } else {
          throw new Error('用户取消保存');
        }
      } catch (error) {
        console.error('使用Picker保存失败，尝试保存到应用目录:', error);
        // 降级方案：保存到应用私有目录
        const exportDir = await this.getPublicExportPath(context);
        const filePath = `${exportDir}/${fileName}`;
        
        const file = await fileIo.open(filePath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE);
        const encoder = new util.TextEncoder();
        const excelData = encoder.encodeInto(excelContent);
        await fileIo.write(file.fd, excelData.buffer);
        await fileIo.close(file.fd);
        
        console.info(`Excel导出到应用目录: ${filePath}`);
        return filePath;
      }
    } catch (error) {
      console.error('Excel导出失败:', JSON.stringify(error));
      throw new Error('Excel导出失败');
    }
  }

  /**
   * 导出为CSV格式（使用文件Picker，无需权限）
   */
  public async exportToCSV(context?: common.UIAbilityContext): Promise<string> {
    try {
      if (!context) {
        throw new Error('缺少应用上下文');
      }
      
      const exportData = await this.exportAllData();
      const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
      const fileName = `wanglaiji_export_${timestamp}.csv`;

      const csvContent = await this.convertToCSV(exportData.records);
      
      // 使用文件Picker保存文件（无需权限）
      try {
        const documentSaveOptions = new picker.DocumentSaveOptions();
        documentSaveOptions.newFileNames = [fileName];
        const documentPicker = new picker.DocumentViewPicker();
        const documentSaveResult = await documentPicker.save(documentSaveOptions);
        
        if (documentSaveResult && documentSaveResult.length > 0) {
          const savedUri = documentSaveResult[0];
          
          // 写入文件
          const file = await fileIo.open(savedUri, fileIo.OpenMode.WRITE_ONLY);
          const encoder = new util.TextEncoder();
          const csvData = encoder.encodeInto(csvContent);
          await fileIo.write(file.fd, csvData.buffer);
          await fileIo.close(file.fd);
          
          console.info(`CSV导出完成: ${savedUri}`);
          return savedUri;
        } else {
          throw new Error('用户取消保存');
        }
      } catch (error) {
        console.error('使用Picker保存失败，尝试保存到应用目录:', error);
        // 降级方案：保存到应用私有目录
        const exportDir = await this.getPublicExportPath(context);
        const filePath = `${exportDir}/${fileName}`;
        
        const file = await fileIo.open(filePath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE);
        const encoder = new util.TextEncoder();
        const csvData = encoder.encodeInto(csvContent);
        await fileIo.write(file.fd, csvData.buffer);
        await fileIo.close(file.fd);
        
        console.info(`CSV导出到应用目录: ${filePath}`);
        return filePath;
      }
    } catch (error) {
      console.error('CSV导出失败:', JSON.stringify(error));
      throw new Error('CSV导出失败');
    }
  }

  /**
   * 转换为CSV格式（包含人物姓名）
   */
  private async convertToCSV(records: HumanRecord[]): Promise<string> {
    const headers = ['时间', '类型', '事件', '人物姓名', '金额', '地点', '备注'];
    const csvRows = [headers.join(',')];
    
    // 获取所有人物数据，建立ID到姓名的映射
    const persons = await this.dataService.getAllPersons();
    const personMap = new Map(persons.map(p => [p.id, p.name]));
    
    for (const record of records) {
      // 使用人物姓名，如果找不到则使用ID
      const personName = personMap.get(record.personId) || record.personId;
      
      const row = [
        new Date(record.eventTime).toLocaleDateString('zh-CN'),
        record.type === 'received' ? '收到' : '送出',
        record.eventType,
        personName, // 显示人物姓名
        record.amount.toString(),
        record.location || '',
        record.remark || ''
      ];
      csvRows.push(row.map(field => `"${field}"`).join(','));
    }
    
    return csvRows.join('\n');
  }

  /**
   * 转换为Excel格式（多工作表）
   */
  private async convertToExcelFormat(exportData: ExportData): Promise<string> {
    const sheets: string[] = [];
    
    // 工作表1: 人情记录（包含人物姓名）
    const recordsSheet = await this.createRecordsSheet(exportData.records, exportData.persons);
    sheets.push(recordsSheet);
    
    // 工作表2: 人物信息
    const personsSheet = this.createPersonsSheet(exportData.persons);
    sheets.push(personsSheet);
    
    // 工作表3: 统计汇总
    const summarySheet = this.createSummarySheet(exportData);
    sheets.push(summarySheet);
    
    return sheets.join('\n\n--- 工作表分隔符 ---\n\n');
  }

  /**
   * 创建记录工作表（包含人物姓名）
   */
  private async createRecordsSheet(records: HumanRecord[], persons: Person[]): Promise<string> {
    const headers = ['记录ID', '时间', '类型', '事件类型', '人物姓名', '金额', '地点', '备注', '创建时间'];
    const csvRows = [headers.join(',')];
    
    // 建立人物ID到姓名的映射
    const personMap = new Map(persons.map(p => [p.id, p.name]));
    
    for (const record of records) {
      // 使用人物姓名，如果找不到则使用ID
      const personName = personMap.get(record.personId) || record.personId;
      
      const row = [
        record.id,
        new Date(record.eventTime).toLocaleDateString('zh-CN'),
        record.type === 'received' ? '收到' : '送出',
        record.eventType,
        personName, // 显示人物姓名而不是ID
        record.amount.toString(),
        record.location || '',
        record.remark || '',
        new Date(record.createTime).toLocaleDateString('zh-CN')
      ];
      csvRows.push(row.map(field => `"${field}"`).join(','));
    }
    
    return `人情记录\n${csvRows.join('\n')}`;
  }

  /**
   * 创建人物工作表
   */
  private createPersonsSheet(persons: Person[]): string {
    const headers = ['人物ID', '姓名', '关系类型', '关系标签', '电话', '头像', '联系人ID', '创建时间'];
    const csvRows = [headers.join(',')];
    
    for (const person of persons) {
      const row = [
        person.id,
        person.name,
        person.relationshipType,
        person.relationshipTags.join(';'),
        person.phone || '',
        person.avatar || '',
        person.contactId || '',
        new Date(person.createTime).toLocaleDateString('zh-CN')
      ];
      csvRows.push(row.map(field => `"${field}"`).join(','));
    }
    
    return `人物信息\n${csvRows.join('\n')}`;
  }

  /**
   * 创建统计汇总工作表
   */
  private createSummarySheet(exportData: ExportData): string {
    const summaryRows = [
      ['统计项目', '数值'],
      ['人物总数', exportData.metadata.personCount.toString()],
      ['记录总数', exportData.metadata.recordCount.toString()],
      ['总金额', exportData.metadata.totalAmount.toString()],
      ['导出时间', exportData.exportTime],
      ['数据版本', exportData.version]
    ];
    
    return `统计汇总\n${summaryRows.map(row => row.join(',')).join('\n')}`;
  }

  // ==================== 数据导入 ====================

  /**
   * 导入数据
   * @param data 要导入的数据
   * @param mode 导入模式：skip(跳过已存在), replace(替换已存在), merge(先清空再导入)
   */
  public async importAllData(data: ExportData, mode: ImportMode = ImportMode.SKIP): Promise<ImportResult> {
    const result: ImportResult = {
      successPersons: 0,
      failedPersons: 0,
      successRecords: 0,
      failedRecords: 0,
      totalPersons: 0,
      totalRecords: 0,
      skippedPersons: 0,
      skippedRecords: 0,
      updatedPersons: 0,
      updatedRecords: 0
    };

    try {
      // 验证数据格式
      if (!this.validateImportData(data)) {
        throw new Error('数据格式不正确');
      }

      // 先检查数据库当前状态
      const currentPersons = await this.dataService.getAllPersons();
      const currentRecords = await this.dataService.getAllRecords();
      console.info(`导入前数据库状态: ${currentPersons.length} 个人物, ${currentRecords.length} 条记录`);
      console.info(`导入模式: ${mode}`);

      // 如果是合并模式，先清空数据库
      if (mode === ImportMode.MERGE) {
        console.info('🔄 合并模式：先清空现有数据...');
        await this.cleanupAllDatabaseData();
        
        // 清空后立即验证
        const verifyPersons = await this.dataService.getAllPersons();
        const verifyRecords = await this.dataService.getAllRecords();
        console.info(`清空后验证: ${verifyPersons.length} 个人物, ${verifyRecords.length} 条记录`);
        
        if (verifyPersons.length > 0 || verifyRecords.length > 0) {
          console.error(`⚠️ 警告：清空后仍有数据残留！人物:${verifyPersons.length}, 记录:${verifyRecords.length}`);
        } else {
          console.info('✓ 数据库已完全清空，开始导入新数据');
        }
      }

      // 导入人物数据
      if (data.persons && Array.isArray(data.persons)) {
        result.totalPersons = data.persons.length;
        console.info(`开始导入 ${result.totalPersons} 个人物...`);
        
        for (const person of data.persons) {
          try {
            const personData = person as Person;
            
            // MERGE模式下直接添加，不检查是否已存在（因为已经清空了）
            if (mode === ImportMode.MERGE) {
              console.info(`正在添加人物: ${personData.name} (ID: ${personData.id})`);
              
              try {
                await this.dataService.addPerson(personData);
                result.successPersons++;
                console.info(`✓ 成功导入人物: ${personData.name}`);
                
                // 验证人物是否真的被添加
                const verifyPerson = await this.dataService.getPersonById(personData.id);
                if (verifyPerson) {
                  console.info(`✓✓ 验证成功，人物已存在于数据库: ${personData.name}`);
                } else {
                  console.error(`✗✗ 验证失败！人物未找到: ${personData.name} (ID: ${personData.id})`);
                }
              } catch (addError) {
                result.failedPersons++;
                result.successPersons--; // 回滚成功计数
                console.error(`✗✗✗ 添加人物时出错: ${personData.name}`);
                
                // 详细的错误信息
                if (addError instanceof Error) {
                  console.error(`错误名称: ${addError.name}`);
                  console.error(`错误消息: ${addError.message}`);
                  console.error(`错误堆栈: ${addError.stack}`);
                } else {
                  console.error(`错误对象类型: ${typeof addError}`);
                  console.error(`错误详情: ${JSON.stringify(addError)}`);
                }
                
                // 输出完整的人物数据用于调试
                console.error(`完整人物数据: ${JSON.stringify(personData)}`);
                
                // 不抛出错误，继续导入其他人物
                // throw new Error('添加人物时出错');
              }
            } else {
              // SKIP和REPLACE模式才需要检查是否已存在
              const existingPerson = await this.dataService.getPersonById(personData.id);
              
              if (existingPerson) {
                // 已存在的处理
                if (mode === ImportMode.SKIP) {
                  console.info(`人物已存在，跳过: ${personData.name} (ID: ${personData.id})`);
                  result.skippedPersons!++;
                  result.failedPersons++;
                } else if (mode === ImportMode.REPLACE) {
                  console.info(`人物已存在，更新: ${personData.name} (ID: ${personData.id})`);
                  await this.dataService.updatePerson(personData.id, personData);
                  result.updatedPersons!++;
                  result.successPersons++;
                  console.info(`✓ 成功更新人物: ${personData.name}`);
                }
              } else {
                // 不存在则添加
                console.info(`正在添加人物: ${personData.name} (ID: ${personData.id})`);
                await this.dataService.addPerson(personData);
                result.successPersons++;
                console.info(`✓ 成功导入人物: ${personData.name}`);
              }
            }
          } catch (error) {
            result.failedPersons++;
            console.error('✗ 导入人物失败:', (person as Person).name, error);
          }
        }
        
        // 人物导入完成后验证
        const personsAfterImport = await this.dataService.getAllPersons();
        console.info(`✓ 人物导入完成，数据库中现有 ${personsAfterImport.length} 个人物`);
      }

      // 导入记录数据
      if (data.records && Array.isArray(data.records)) {
        result.totalRecords = data.records.length;
        console.info(`开始导入 ${result.totalRecords} 条记录...`);
        
        // 在MERGE模式下，先验证所有需要的人物是否都已导入
        if (mode === ImportMode.MERGE) {
          const currentPersons = await this.dataService.getAllPersons();
          const personIds = new Set(currentPersons.map(p => p.id));
          console.info(`当前数据库中的人物数量: ${currentPersons.length}`);
          console.info(`人物ID列表: ${Array.from(personIds).slice(0, 10).join(', ')}...`);
          
          // 检查是否有记录关联到不存在的人物
          const missingPersons: string[] = [];
          const missingPersonDetails: string[] = [];
          for (const record of data.records) {
            const recordData = record as HumanRecord;
            if (!personIds.has(recordData.personId)) {
              if (!missingPersons.includes(recordData.personId)) {
                missingPersons.push(recordData.personId);
                missingPersonDetails.push(`${recordData.personId} (记录:${recordData.id})`);
              }
            }
          }
          
          if (missingPersons.length > 0) {
            console.error(`❌❌❌ 严重错误：有 ${missingPersons.length} 条记录关联到不存在的人物！`);
            console.error(`缺失的人物ID: ${missingPersons.slice(0, 10).join(', ')}${missingPersons.length > 10 ? '...' : ''}`);
            console.error(`详细信息: ${missingPersonDetails.slice(0, 5).join(', ')}...`);
            console.error(`这些记录将无法添加到数据库（外键约束失败）！`);
            console.error(`解决方案：检查备份文件，确保 persons 数组包含这些人物`);
            
            // 检查备份文件中是否有这些人物
            console.info(`正在检查备份文件中的人物数据...`);
            const backupPersonIds = new Set(data.persons.map(p => p.id));
            const notInBackup: string[] = [];
            for (const pid of missingPersons) {
              if (!backupPersonIds.has(pid)) {
                notInBackup.push(pid);
              }
            }
            if (notInBackup.length > 0) {
              console.error(`❌ 这些人物ID在备份文件的 persons 数组中也不存在：`);
              console.error(`${notInBackup.slice(0, 10).join(', ')}`);
              console.error(`备份文件已损坏或不完整！`);
            } else {
              console.error(`备份文件中有这些人物，但它们没有被成功导入到数据库！`);
              console.error(`请检查上面的人物导入日志，看为什么这些人物导入失败`);
            }
          } else {
            console.info(`✓ 所有记录关联的人物都已存在`);
          }
        }
        
        for (const record of data.records) {
          try {
            const recordData = record as HumanRecord;
            console.info(`检查记录: ${recordData.id}, 类型: ${recordData.type}, 金额: ${recordData.amount}`);
            
            // MERGE模式下直接添加，不检查是否已存在（因为已经清空了）
            if (mode === ImportMode.MERGE) {
              console.info(`正在添加记录: ${recordData.id}, 人物ID: ${recordData.personId}`);
              
              try {
                const addedId = await this.dataService.addRecord(recordData);
                result.successRecords++;
                console.info(`✓ 成功导入记录: ${recordData.id}, 返回ID: ${addedId}`);
                
                // 验证记录是否真的被添加
                const verifyRecord = await this.dataService.getRecordById(recordData.id);
                if (verifyRecord) {
                  console.info(`✓✓ 验证成功，记录已存在于数据库: ${recordData.id}`);
                } else {
                  console.error(`✗✗ 验证失败！记录未找到: ${recordData.id}`);
                  console.error(`验证失败详情: 记录ID=${recordData.id}, 人物ID=${recordData.personId}, 金额=${recordData.amount}`);
                  // 验证失败但不抛出错误，继续导入其他记录
                }
              } catch (addError) {
                result.failedRecords++;
                result.successRecords--; // 回滚成功计数
                console.error(`✗✗✗ 添加记录时出错: ${recordData.id}`);
                
                // 详细的错误信息
                if (addError instanceof Error) {
                  console.error(`错误名称: ${addError.name}`);
                  console.error(`错误消息: ${addError.message}`);
                  console.error(`错误堆栈: ${addError.stack}`);
                } else {
                  console.error(`错误对象类型: ${typeof addError}`);
                  console.error(`错误详情: ${JSON.stringify(addError)}`);
                }
                
                // 输出完整的记录数据用于调试
                console.error(`完整记录数据: ${JSON.stringify(recordData)}`);
                
                // 检查人物是否存在
                try {
                  const person = await this.dataService.getPersonById(recordData.personId);
                  if (person) {
                    console.error(`✓ 人物存在: ${person.name} (ID: ${recordData.personId})`);
                  } else {
                    console.error(`✗ 人物不存在！personId=${recordData.personId}`);
                    console.error(`这是外键约束失败的原因！`);
                  }
                } catch (personCheckError) {
                  console.error(`检查人物时出错: ${personCheckError}`);
                }
                
                // 不抛出错误，继续导入其他记录
                // throw new Error('添加记录时出错');
              }
            } else {
              // SKIP和REPLACE模式才需要检查是否已存在
              const existingRecord = await this.dataService.getRecordById(recordData.id);
              
              if (existingRecord) {
                // 已存在的处理
                if (mode === ImportMode.SKIP) {
                  console.info(`记录已存在，跳过: ${recordData.id}`);
                  result.skippedRecords!++;
                  result.failedRecords++;
                } else if (mode === ImportMode.REPLACE) {
                  console.info(`记录已存在，更新: ${recordData.id}`);
                  await this.dataService.updateRecord(recordData.id, recordData);
                  result.updatedRecords!++;
                  result.successRecords++;
                  console.info(`✓ 成功更新记录: ${recordData.id}`);
                }
              } else {
                // 不存在则添加
                console.info(`正在添加记录: ${recordData.id}, 人物ID: ${recordData.personId}`);
                const addedId = await this.dataService.addRecord(recordData);
                result.successRecords++;
                console.info(`✓ 成功导入记录: ${recordData.id}, 返回ID: ${addedId}`);
                
                // 验证记录是否真的被添加
                const verifyRecord = await this.dataService.getRecordById(recordData.id);
                if (verifyRecord) {
                  console.info(`✓✓ 验证成功，记录已存在于数据库: ${recordData.id}`);
                } else {
                  console.error(`✗✗ 验证失败！记录未找到: ${recordData.id}`);
                }
              }
            }
          } catch (error) {
            result.failedRecords++;
            console.error('✗ 导入记录失败:', (record as HumanRecord).id, JSON.stringify(error));
          }
        }
      }

      // 导入后检查数据库状态（使用两种查询方式对比）
      const afterPersons = await this.dataService.getAllPersons();
      const afterRecords = await this.dataService.getAllRecords();
      const personCountDirect = await this.dataService.getPersonCount();
      const recordCountDirect = await this.dataService.getRecordCount();
      
      console.info(`导入后数据库状态:`);
      console.info(`  - getAllPersons(): ${afterPersons.length} 个人物`);
      console.info(`  - getPersonCount(): ${personCountDirect} 个人物 (直接查询)`);
      console.info(`  - getAllRecords(): ${afterRecords.length} 条记录`);
      console.info(`  - getRecordCount(): ${recordCountDirect} 条记录 (直接查询)`);
      
      // 详细的导入结果统计
      console.info('================== 导入结果统计 ==================');
      console.info(`📊 人物数据:`);
      console.info(`   - 应导入: ${result.totalPersons} 个`);
      console.info(`   - 成功: ${result.successPersons} 个`);
      console.info(`   - 失败: ${result.failedPersons} 个`);
      console.info(`   - 跳过: ${result.skippedPersons || 0} 个`);
      console.info(`   - 更新: ${result.updatedPersons || 0} 个`);
      console.info(`📝 记录数据:`);
      console.info(`   - 应导入: ${result.totalRecords} 条`);
      console.info(`   - 成功: ${result.successRecords} 条`);
      console.info(`   - 失败: ${result.failedRecords} 条`);
      console.info(`   - 跳过: ${result.skippedRecords || 0} 条`);
      console.info(`   - 更新: ${result.updatedRecords || 0} 条`);
      console.info(`💾 数据库最终状态:`);
      console.info(`   - 人物总数 (JOIN查询): ${afterPersons.length} 个`);
      console.info(`   - 人物总数 (直接查询): ${personCountDirect} 个`);
      console.info(`   - 记录总数 (JOIN查询): ${afterRecords.length} 条`);
      console.info(`   - 记录总数 (直接查询): ${recordCountDirect} 条`);
      console.info('================================================');
      
      // 如果两种查询结果不一致，输出警告
      if (afterRecords.length !== recordCountDirect) {
        console.error(`⚠️⚠️⚠️ 警告：记录数量不一致！`);
        console.error(`  LEFT JOIN查询: ${afterRecords.length} 条`);
        console.error(`  直接查询: ${recordCountDirect} 条`);
        console.error(`  可能原因：有 ${recordCountDirect - afterRecords.length} 条记录关联的人物不存在`);
      }
      
      // 如果导入后记录数为0，但应该有记录，输出警告
      if (result.totalRecords > 0 && recordCountDirect === 0) {
        console.error('❌❌❌ 严重错误：应导入 ' + result.totalRecords + ' 条记录，但数据库中为0！');
        console.error('可能原因：');
        console.error('1. 记录导入过程中全部失败');
        console.error('2. 数据库事务未提交');
        console.error('3. 数据库约束导致插入失败');
        console.error('请查看上面的错误日志了解具体失败原因');
      } else if (result.totalRecords > 0 && recordCountDirect > 0 && afterRecords.length === 0) {
        console.error('❌❌❌ 严重错误：数据库中有 ' + recordCountDirect + ' 条记录，但JOIN查询为0！');
        console.error('原因：所有记录关联的人物都不存在！');
        console.error('解决：确保备份文件同时包含人物和记录数据');
      }
      
      return result;
    } catch (error) {
      console.error('数据导入失败:', JSON.stringify(error));
      throw new Error('数据导入失败');
    }
  }

  /**
   * 验证导入数据
   */
  private validateImportData(data: ExportData): boolean {
    try {
      // 基础结构验证
      if (!data || typeof data !== 'object') {
        console.error('数据格式错误: 不是有效的对象');
        return false;
      }

      // 版本验证
      if (!data.version || typeof data.version !== 'string') {
        console.error('数据格式错误: 缺少版本信息');
        return false;
      }

      // 人物数据验证
      if (data.persons && !Array.isArray(data.persons)) {
        console.error('数据格式错误: 人物数据不是数组');
        return false;
      }

      if (data.persons) {
        for (let i = 0; i < data.persons.length; i++) {
          const person = data.persons[i];
          if (!person.id || !person.name || !person.relationshipType) {
            console.error(`人物数据格式错误: 第${i+1}个人物缺少必要字段`);
            return false;
          }
        }
      }

      // 记录数据验证
      if (data.records && !Array.isArray(data.records)) {
        console.error('数据格式错误: 记录数据不是数组');
        return false;
      }

      if (data.records) {
        for (let i = 0; i < data.records.length; i++) {
          const record = data.records[i];
          if (!record.id || !record.type || !record.eventType || 
              typeof record.amount !== 'number' || !record.personId) {
            console.error(`记录数据格式错误: 第${i+1}条记录缺少必要字段`);
            return false;
          }
        }
      }

      console.info('数据验证通过');
      return true;
    } catch (error) {
      console.error('数据验证失败:', JSON.stringify(error));
      return false;
    }
  }

  // ==================== 云端同步 ====================

  /**
   * 启用云端同步
   */
  public async enableCloudSync(): Promise<void> {
    try {
      // 这里应该实现云端同步逻辑
      // 包括用户认证、数据上传、冲突解决等
      console.info('云端同步功能开发中...');
    } catch (error) {
      console.error('启用云端同步失败:', JSON.stringify(error));
      throw new Error('启用云端同步失败');
    }
  }

  /**
   * 禁用云端同步
   */
  public async disableCloudSync(): Promise<void> {
    try {
      // 停止同步服务
      console.info('云端同步已禁用');
    } catch (error) {
      console.error('禁用云端同步失败:', JSON.stringify(error));
      throw new Error('禁用云端同步失败');
    }
  }

  /**
   * 手动同步
   */
  public async manualSync(): Promise<void> {
    try {
      // 执行手动同步
      console.info('手动同步功能开发中...');
    } catch (error) {
      console.error('手动同步失败:', JSON.stringify(error));
      throw new Error('手动同步失败');
    }
  }

  // ==================== 数据清理 ====================

  /**
   * 清理过期数据
   */
  public async cleanupExpiredData(daysToKeep: number = 365): Promise<void> {
    try {
      const cutoffTime = Date.now() - (daysToKeep * 24 * 60 * 60 * 1000);
      const records = await this.dataService.getAllRecords();
      
      for (const record of records) {
        if (record.createTime < cutoffTime) {
          await this.dataService.deleteRecord(record.id);
        }
      }
      
      console.info(`清理了 ${daysToKeep} 天前的数据`);
    } catch (error) {
      console.error('清理数据失败:', JSON.stringify(error));
      throw new Error('清理数据失败');
    }
  }

  /**
   * 清理所有数据库数据（人物和记录）
   * 不清理导出的文件
   * 使用 DELETE 语句彻底清空，比逐个删除更可靠
   */
  public async cleanupAllDatabaseData(): Promise<CleanupResult> {
    const result: CleanupResult = {
      deletedPersons: 0,
      deletedRecords: 0
    };

    try {
      console.info('开始清理所有数据库数据...');

      // 先获取统计数据
      const recordsBefore = await this.dataService.getAllRecords();
      const personsBefore = await this.dataService.getAllPersons();
      
      console.info(`准备删除 ${recordsBefore.length} 条记录和 ${personsBefore.length} 个人物`);

      // 方法1：使用 DELETE 语句彻底清空（推荐）
      console.info('正在清空记录表...');
      result.deletedRecords = await this.dataService.deleteAllRecords();
      console.info(`✓ 已清空 ${result.deletedRecords} 条记录`);

      console.info('正在清空人物表...');
      result.deletedPersons = await this.dataService.deleteAllPersons();
      console.info(`✓ 已清空 ${result.deletedPersons} 个人物`);

      // 验证清理结果
      const remainingRecords = await this.dataService.getAllRecords();
      const remainingPersons = await this.dataService.getAllPersons();
      
      console.info('清理后验证:');
      console.info(`剩余记录: ${remainingRecords.length} 条`);
      console.info(`剩余人物: ${remainingPersons.length} 个`);
      
      if (remainingRecords.length > 0 || remainingPersons.length > 0) {
        console.error('❌ 清理不完整！仍有数据残留');
        console.error(`残留记录: ${remainingRecords.length} 条`);
        console.error(`残留人物: ${remainingPersons.length} 个`);
        
        // 如果还有残留，再次尝试逐个删除
        console.warn('尝试二次清理...');
        for (const record of remainingRecords) {
          try {
            await this.dataService.deleteRecord(record.id);
          } catch (error) {
            console.error(`删除记录失败: ${record.id}`, error);
          }
        }
        for (const person of remainingPersons) {
          try {
            await this.dataService.deletePerson(person.id);
          } catch (error) {
            console.error(`删除人物失败: ${person.id}`, error);
          }
        }
        
        // 再次验证
        const finalRecords = await this.dataService.getAllRecords();
        const finalPersons = await this.dataService.getAllPersons();
        if (finalRecords.length > 0 || finalPersons.length > 0) {
          throw new Error(`清理失败: 仍剩余 ${finalPersons.length} 个人物, ${finalRecords.length} 条记录`);
        }
      }

      console.info('✅ 数据库清理完成并验证通过', result);
      return result;
    } catch (error) {
      console.error('清理数据库失败:', JSON.stringify(error));
      throw new Error('清理数据库失败');
    }
  }

  /**
   * 获取存储统计
   */
  public async getStorageStats(context?: common.UIAbilityContext): Promise<StorageStats> {
    try {
      if (!context) {
        console.warn('未提供上下文，返回空统计');
        const emptyStats = new StorageStatsImpl();
        return emptyStats;
      }
      
      const filesDir = context.filesDir;
      
      const backupDir = `${filesDir}/${this.BACKUP_DIR}`;
      const oldExportDir = `${filesDir}/${this.EXPORT_DIR}`;
      const publicExportDir = `${context.cacheDir}/Documents/wanglaiji_exports`;
      
      const backupSize = await this.getDirectorySize(backupDir);
      const oldExportSize = await this.getDirectorySize(oldExportDir);
      const publicExportSize = await this.getDirectorySize(publicExportDir);
      const exportSize = oldExportSize + publicExportSize;
      
      const stats = new StorageStatsImpl();
      stats.backupSize = backupSize;
      stats.exportSize = exportSize;
      stats.totalSize = backupSize + exportSize;
      return stats;
    } catch (error) {
      console.error('获取存储统计失败:', JSON.stringify(error));
      const emptyStats = new StorageStatsImpl();
      return emptyStats;
    }
  }

  /**
   * 获取导出文件列表
   */
  public async getExportFileList(context?: common.UIAbilityContext): Promise<string[]> {
    try {
      if (!context) {
        console.warn('未提供上下文，返回空列表');
        return [];
      }
      
      const exportDir = await this.getPublicExportPath(context);
      const files: string[] = [];
      
      try {
        const fileList = fileIo.listFileSync(exportDir);
        for (const fileName of fileList) {
          files.push(fileName);
        }
      } catch (error) {
        console.warn('读取导出目录失败:', JSON.stringify(error));
      }
      
      return files.sort().reverse(); // 按时间倒序
    } catch (error) {
      console.error('获取导出文件列表失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 删除导出文件
   */
  public async deleteExportFile(context: common.UIAbilityContext, fileName: string): Promise<void> {
    try {
      const exportDir = await this.getPublicExportPath(context);
      const filePath = `${exportDir}/${fileName}`;
      await fileIo.unlink(filePath);
      console.info('导出文件删除成功:', filePath);
    } catch (error) {
      console.error('删除导出文件失败:', JSON.stringify(error));
      throw new Error('删除导出文件失败');
    }
  }

  /**
   * 获取目录大小
   */
  private async getDirectorySize(dirPath: string): Promise<number> {
    try {
      let totalSize = 0;
      const files = fileIo.listFileSync(dirPath);
      
      for (const fileName of files) {
        const stat = await fileIo.stat(`${dirPath}/${fileName}`);
        totalSize += stat.size;
      }
      
      return totalSize;
    } catch (error) {
      return 0;
    }
  }
}
