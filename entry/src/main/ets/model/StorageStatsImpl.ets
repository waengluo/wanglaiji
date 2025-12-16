/**
 * 存储统计接口
 */
export interface StorageStats {
  backupSize: number;
  exportSize: number;
  totalSize: number;
}

/**
 * 存储统计数据接口
 */
interface StorageStatsData {
  backupSize?: number;
  exportSize?: number;
  totalSize?: number;
}

/**
 * 存储统计实现类
 */
export class StorageStatsImpl implements StorageStats {
  backupSize: number = 0;
  exportSize: number = 0;
  totalSize: number = 0;

  constructor(data?: StorageStatsData) {
    if (data) {
      this.backupSize = data.backupSize ?? 0;
      this.exportSize = data.exportSize ?? 0;
      this.totalSize = data.totalSize ?? 0;
    }
  }
}
