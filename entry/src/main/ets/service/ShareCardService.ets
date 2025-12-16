/**
 * 分享卡片生成服务
 * 生成可分享的图片卡片
 */

import { HumanRecord, RecordType, EventType } from '../model/DataModels';
import { AnnualReport } from './AnnualReportService';

/**
 * 记录分享卡片数据
 */
export interface RecordShareCard {
  // 记录类型
  recordType: RecordType;
  
  // 事件类型名称
  eventTypeName: string;
  
  // 人物姓名
  personName: string;
  
  // 金额
  amount: number;
  
  // 时间
  eventTime: number;
  
  // 地点
  location?: string;
  
  // 备注
  remark?: string;
  
  // 创建时间
  createTime: number;
}

/**
 * 年度报告分享卡片数据
 */
export interface AnnualReportShareCard {
  // 年份
  year: number;
  
  // 总往来金额
  totalAmount: number;
  
  // 总收入
  totalReceived: number;
  
  // 总支出
  totalSent: number;
  
  // 净差额
  netAmount: number;
  
  // 往来次数
  totalRecords: number;
  
  // 往来人数
  totalPersons: number;
  
  // 达成成就数
  achievementCount: number;
}

/**
 * 分享卡片生成服务
 */
export class ShareCardService {
  private static instance: ShareCardService;

  private constructor() {
  }

  /**
   * 获取单例实例
   */
  public static getInstance(): ShareCardService {
    if (!ShareCardService.instance) {
      ShareCardService.instance = new ShareCardService();
    }
    return ShareCardService.instance;
  }

  /**
   * 从记录生成分享卡片数据
   */
  public createRecordShareCard(
    record: HumanRecord,
    personName: string,
    eventTypeName: string
  ): RecordShareCard {
    const card: RecordShareCard = {
      recordType: record.type,
      eventTypeName: eventTypeName,
      personName: personName,
      amount: record.amount,
      eventTime: record.eventTime,
      location: record.location,
      remark: record.remark,
      createTime: Date.now()
    };
    
    return card;
  }

  /**
   * 从年度报告生成分享卡片数据
   */
  public createAnnualReportShareCard(report: AnnualReport): AnnualReportShareCard {
    const achievementCount = report.achievements.filter(a => a.achieved).length;
    
    const card: AnnualReportShareCard = {
      year: report.year,
      totalAmount: report.basicStats.totalReceived + report.basicStats.totalSent,
      totalReceived: report.basicStats.totalReceived,
      totalSent: report.basicStats.totalSent,
      netAmount: report.basicStats.netAmount,
      totalRecords: report.basicStats.totalRecords,
      totalPersons: report.basicStats.totalPersons,
      achievementCount: achievementCount
    };
    
    return card;
  }

  /**
   * 生成记录分享文本
   */
  public generateRecordShareText(card: RecordShareCard): string {
    const typeText = card.recordType === RecordType.RECEIVED ? '收到' : '送出';
    const dateText = new Date(card.eventTime).toLocaleDateString('zh-CN');
    
    let text = `📝 人情往来记录\n\n`;
    text += `${typeText} ${card.eventTypeName}\n`;
    text += `👤 ${card.personName}\n`;
    text += `💰 ¥${Math.round(card.amount)}\n`;
    text += `📅 ${dateText}\n`;
    
    if (card.location) {
      text += `📍 ${card.location}\n`;
    }
    
    if (card.remark) {
      text += `📋 ${card.remark}\n`;
    }
    
    text += `\n记录于 ${new Date(card.createTime).toLocaleString('zh-CN')}\n`;
    text += `\n━━━━━━━━━━━━━━━━\n`;
    text += `往来记 - 智能人情管家`;
    
    return text;
  }

  /**
   * 生成年度报告分享文本
   */
  public generateAnnualReportShareText(card: AnnualReportShareCard): string {
    const balanceStatus = card.netAmount >= 0 ? '盈余' : '亏欠';
    
    let text = `🎊 ${card.year}年人情往来年度报告\n\n`;
    text += `━━━━━━━━━━━━━━━━━━━━\n\n`;
    text += `💰 总往来金额：¥${Math.round(card.totalAmount)}\n`;
    text += `👥 往来人数：${card.totalPersons}人\n`;
    text += `📊 往来次数：${card.totalRecords}笔\n\n`;
    text += `📈 总收入：¥${Math.round(card.totalReceived)}\n`;
    text += `📉 总支出：¥${Math.round(card.totalSent)}\n`;
    text += `💎 净${balanceStatus}：¥${Math.abs(Math.round(card.netAmount))}\n\n`;
    text += `🏆 达成成就：${card.achievementCount}个\n\n`;
    text += `━━━━━━━━━━━━━━━━━━━━\n\n`;
    text += `感谢有你们的陪伴\n`;
    text += `让${card.year}年充满温暖！\n\n`;
    text += `往来记 - 智能人情管家`;
    
    return text;
  }
}
