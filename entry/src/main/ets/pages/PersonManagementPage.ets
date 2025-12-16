/**
 * 人物管理页面
 * 管理所有人物信息和关系
 */

import { DataService } from '../service/DataService';
import { Person, PersonDetail, RelationshipType, RelationshipConfig } from '../model/DataModels';
import { ThemeConstants } from '../common/ThemeConstants';
import { router, promptAction } from '@kit.ArkUI';
import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
// import { Blank } from '@ohos.arkui.advanced';

@Entry
@Component
struct PersonManagementPage {
  @State persons: Person[] = [];
  @State personDetails: PersonDetail[] = [];
  @State loading: boolean = true;
  @State searchKeyword: string = '';
  @State selectedRelationship: RelationshipType | null = null;
  @State showAddPerson: boolean = false;
  @State showEditPerson: boolean = false;
  @State editingPerson: Person | null = null;
  @State editPersonName: string = '';
  @State editPersonRelationship: RelationshipType = RelationshipType.OTHER;
  @State addPersonName: string = '';
  @State addPersonRelationship: RelationshipType = RelationshipType.OTHER;
  @State sortBy: 'name' | 'netAmount' | 'recordCount' = 'name';
  @State sortOrder: 'asc' | 'desc' = 'asc';

  private dataService: DataService = DataService.getInstance();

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
      this.persons = await this.dataService.getAllPersons();
      this.personDetails = await this.loadPersonDetails();
      this.loading = false;
    } catch (error) {
      console.error('加载人物数据失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  /**
   * 加载人物详情
   */
  private async loadPersonDetails(): Promise<PersonDetail[]> {
    try {
      const details: PersonDetail[] = [];
      
      for (const person of this.persons) {
        const detail = await this.dataService.getPersonDetail(person.id);
        if (detail) {
          details.push(detail);
        }
      }
      
      return this.sortPersonDetails(details);
    } catch (error) {
      console.error('加载人物详情失败:', JSON.stringify(error));
      return [];
    }
  }

  /**
   * 排序人物详情
   */
  private sortPersonDetails(details: PersonDetail[]): PersonDetail[] {
    return details.sort((a, b) => {
      let comparison = 0;
      
      switch (this.sortBy) {
        case 'name':
          comparison = a.person.name.localeCompare(b.person.name);
          break;
        case 'netAmount':
          comparison = Math.abs(a.netAmount) - Math.abs(b.netAmount);
          break;
        case 'recordCount':
          comparison = a.recordCount - b.recordCount;
          break;
      }
      
      return this.sortOrder === 'asc' ? comparison : -comparison;
    });
  }

  /**
   * 搜索人物
   */
  private async searchPersons() {
    if (this.searchKeyword.trim() === '') {
      await this.loadData();
      return;
    }

    try {
      this.loading = true;
      const allPersons = await this.dataService.getAllPersons();
      this.persons = allPersons.filter(person => 
        person.name.toLowerCase().includes(this.searchKeyword.toLowerCase())
      );
      this.personDetails = await this.loadPersonDetails();
      this.loading = false;
    } catch (error) {
      console.error('搜索人物失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  /**
   * 按关系类型筛选
   */
  private async filterByRelationship(relationshipType: RelationshipType | null) {
    this.selectedRelationship = relationshipType;
    
    try {
      this.loading = true;
      const allPersons = await this.dataService.getAllPersons();
      this.persons = relationshipType ? 
        allPersons.filter(person => person.relationshipType === relationshipType) :
        allPersons;
      this.personDetails = await this.loadPersonDetails();
      this.loading = false;
    } catch (error) {
      console.error('筛选人物失败:', JSON.stringify(error));
      this.loading = false;
    }
  }

  /**
   * 切换排序方式
   */
  private async switchSort(sortBy: 'name' | 'netAmount' | 'recordCount') {
    if (this.sortBy === sortBy) {
      this.sortOrder = this.sortOrder === 'asc' ? 'desc' : 'asc';
    } else {
      this.sortBy = sortBy;
      this.sortOrder = 'asc';
    }
    
    this.personDetails = this.sortPersonDetails(this.personDetails);
  }

  /**
   * 确认删除人物
   */
  private confirmDeletePerson(person: Person) {
    promptAction.showDialog({
      title: '确认删除',
      message: `确定要删除 "${person.name}" 吗？\n删除后将无法恢复，相关的人情记录也会被删除。`,
      buttons: [
        {
          text: '取消',
          color: '#8C8C8C'
        },
        {
          text: '删除',
          color: '#FF4444'
        }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.deletePerson(person);
      }
    }).catch((error: Error) => {
      console.error('显示删除确认对话框失败:', JSON.stringify(error));
    });
  }

  /**
   * 删除人物
   */
  private async deletePerson(person: Person) {
    try {
      await this.dataService.deletePerson(person.id);
      await this.loadData();
      
      promptAction.showToast({
        message: `已删除 "${person.name}"`,
        duration: 2000
      });
    } catch (error) {
      console.error('删除人物失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '删除失败，请重试',
        duration: 2000
      });
    }
  }

  /**
   * 获取人物详情
   */
  private getPersonDetail(personId: string): PersonDetail | null {
    return this.personDetails.find(detail => detail.person.id === personId) || null;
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

      // 排序栏
      this.buildSortBar()

      // 关系类型筛选
      this.buildRelationshipFilter()

      // 内容区域
      if (this.loading) {
        this.buildLoadingView()
      } else if (this.persons.length === 0) {
        this.buildEmptyView()
      } else {
        this.buildPersonList()
      }

      // 编辑人物对话框
      if (this.showEditPerson) {
        this.buildEditPersonDialog()
      }

      // 添加人物对话框
      if (this.showAddPerson) {
        this.buildAddPersonDialog()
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

      Text('人物管理')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .margin({ left: 16 })

      // Spacer()
      Row()
        .layoutWeight(1.0)  // 占据剩余空间

      Image($r('app.media.ic_add_01'))
        .width(24)
        .height(24)
        .margin({ left: 12 })
        .fillColor(Color.White)
        .onClick(() => {
          this.addPerson();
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
   * 构建搜索栏
   */
  @Builder
  buildSearchBar() {
    Row() {
      TextInput({ placeholder: '搜索人物...' })
        .fontSize(16)
        .onChange((value: string) => {
          this.searchKeyword = value;
        })
        .onSubmit(() => {
          this.searchPersons();
        })
        .layoutWeight(1)
        .height(40)
        .backgroundColor('#FFFFFF')
        .fontColor('#000000') // 改为黑色文字
        .placeholderColor('#999999') // 占位文字灰色
        .borderRadius(20)
        .padding({ left: 16, right: 16 })

      Button('搜索')
        .fontSize(14)
        .fontColor('#CA3A32')
        .backgroundColor('#F0F8FF')
        .borderRadius(20)
        .height(40)
        .padding({ left: 16, right: 16 })
        .margin({ left: 12 })
        .onClick(() => {
          this.searchPersons();
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建排序栏
   */
  @Builder
  buildSortBar() {
    Row() {
      Text(`共 ${this.persons.length} 人`)
        .fontSize(14)
        .fontColor('#666666')

      // Spacer()

      // Row() {
      //   Button('姓名')
      //     .fontSize(12)
      //     .fontColor(this.sortBy === 'name' ? '#FFFFFF' : '#CA3A32')
      //     .backgroundColor(this.sortBy === 'name' ? '#CA3A32' : '#F0F8FF')
      //     .borderRadius(6)
      //     .height(32)
      //     .padding({ left: 12, right: 12 })
      //     .onClick(() => {
      //       this.switchSort('name');
      //     })
      //
      //   Button('净额')
      //     .fontSize(12)
      //     .fontColor(this.sortBy === 'netAmount' ? '#FFFFFF' : '#CA3A32')
      //     .backgroundColor(this.sortBy === 'netAmount' ? '#CA3A32' : '#F0F8FF')
      //     .borderRadius(6)
      //     .height(32)
      //     .padding({ left: 12, right: 12 })
      //     .margin({ left: 8 })
      //     .onClick(() => {
      //       this.switchSort('netAmount');
      //     })
      //
      //   Button('记录数')
      //     .fontSize(12)
      //     .fontColor(this.sortBy === 'recordCount' ? '#FFFFFF' : '#CA3A32')
      //     .backgroundColor(this.sortBy === 'recordCount' ? '#CA3A32' : '#F0F8FF')
      //     .borderRadius(6)
      //     .height(32)
      //     .padding({ left: 12, right: 12 })
      //     .margin({ left: 8 })
      //     .onClick(() => {
      //       this.switchSort('recordCount');
      //     })
      // }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor('#FFFFFF')
  }

  /**
   * 构建关系类型筛选
   */
  @Builder
  buildRelationshipFilter() {
    Scroll() {
      Row() {
        Button('全部')
          .fontSize(12)
          .fontColor(this.selectedRelationship === null ? '#FFFFFF' : '#CA3A32')
          .backgroundColor(this.selectedRelationship === null ? '#CA3A32' : '#F0F8FF')
          .borderRadius(6)
          .height(32)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            this.filterByRelationship(null);
          })

        ForEach(this.relationshipConfigs, (config: RelationshipConfig) => {
          Button(config.name)
            .fontSize(12)
            .fontColor(this.selectedRelationship === config.type ? '#FFFFFF' : '#CA3A32')
            .backgroundColor(this.selectedRelationship === config.type ? '#CA3A32' : '#F0F8FF')
            .borderRadius(6)
            .height(32)
            .padding({ left: 12, right: 12 })
            .margin({ left: 8 })
            .onClick(() => {
              this.filterByRelationship(config.type);
            })
        })
      }
      .padding({ left: 16, right: 16 })
    }
    .width('100%')
    .height(48)
    .backgroundColor('#FFFFFF')
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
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
        .width(120)
        .height(120)
        .opacity(0.5)
      
      Text('暂无人物')
        .fontSize(18)
        .fontColor('#999999')
        .margin({ top: 24 })
      
      Text('点击右上角"+"按钮添加人物')
        .fontSize(14)
        .fontColor('#CCCCCC')
        .margin({ top: 8 })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  /**
   * 构建人物列表
   */
  @Builder
  buildPersonList() {
    Scroll() {
      Column() {
        ForEach(this.persons, (person: Person, index: number) => {
          this.buildPersonItem(person, index)
        })
      }
      .padding(16)
    }
    .layoutWeight(1)
  }

  /**
   * 构建人物项
   */
  @Builder
  buildPersonItem(person: Person, index: number) {
    Column() {
      Row() {
        // 头像
        Column() {
          if (person.avatar) {
            Image(person.avatar)
              .width(50)
              .height(50)
              .borderRadius(25)
          } else {
            Text(this.getRelationshipConfig(person.relationshipType).icon)
              .fontSize(24)
              .width(50)
              .height(50)
              .textAlign(TextAlign.Center)
              .lineHeight(50)
              .backgroundColor(this.getRelationshipConfig(person.relationshipType).color + '20')
              .borderRadius(25)
          }
        }
        .alignItems(HorizontalAlign.Center)

        // 人物信息
        Column() {
          Row() {
            Text(person.name)
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
              .fontColor('#333333')
              .layoutWeight(1)

            Text(this.getRelationshipConfig(person.relationshipType).name)
              .fontSize(12)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getRelationshipConfig(person.relationshipType).color)
              .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              .borderRadius(4)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          .margin({ bottom: 8 })

          if (this.getPersonDetail(person.id) && (this.getPersonDetail(person.id)?.lastRecordTime || 0) > 0) {
            Text(`最后往来: ${new Date(this.getPersonDetail(person.id)?.lastRecordTime || 0).toLocaleDateString('zh-CN')}`)
              .fontSize(12)
              .fontColor('#CCCCCC')
              .alignSelf(ItemAlign.Start)
              .margin({ top: 4 })
          } else if (!this.getPersonDetail(person.id)) {
            Text('暂无往来记录')
              .fontSize(12)
              .fontColor('#CCCCCC')
              .alignSelf(ItemAlign.Start)
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })

        // 操作按钮
        Row() {
          // 编辑按钮
          Column() {
            Text('✏️')
              .fontSize(16)
          }
          .width(32)
          .height(32)
          .backgroundColor('#E6F7FF')
          .borderRadius(16)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.editPerson(person);
          })
          .margin({ right: 8 })

          // 删除按钮
          Column() {
            Text('🗑️')
              .fontSize(16)
          }
          .width(32)
          .height(32)
          .backgroundColor('#fff5c3c3')
          .borderRadius(16)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.confirmDeletePerson(person);
          })
        }
        .margin({ left: 8 })
      }
      .width('100%')
      .padding(16)
      .alignItems(VerticalAlign.Center)

      // 关系标签
      if (person.relationshipTags.length > 0) {
        Row() {
          ForEach(person.relationshipTags, (tag: string) => {
            Text(tag)
              .fontSize(10)
              .fontColor('#666666')
              .backgroundColor('#F0F0F0')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(3)
              .margin({ right: 4 })
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
        .padding({ left: 16, right: 16, bottom: 12 })
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
    .shadow({
      radius: 4,
      color: '#1A000000',
      offsetX: 0,
      offsetY: 2
    })
  }

  /**
   * 编辑人物
   */
  private editPerson(person: Person) {
    console.info('编辑人物:', person.name);
    
    // 设置编辑状态
    this.editingPerson = person;
    this.editPersonName = person.name;
    this.editPersonRelationship = person.relationshipType;
    this.showEditPerson = true;
  }

  /**
   * 保存编辑的人物信息
   */
  private async saveEditPerson() {
    if (!this.editingPerson || !this.editPersonName.trim()) {
      promptAction.showToast({
        message: '请输入姓名',
        duration: 2000
      });
      return;
    }

    try {
      await this.updatePerson(this.editingPerson.id, this.editPersonName.trim(), this.editPersonRelationship);
      this.showEditPerson = false;
      this.editingPerson = null;
    } catch (error) {
      console.error('保存编辑失败:', JSON.stringify(error));
    }
  }

  /**
   * 取消编辑
   */
  private cancelEditPerson() {
    this.showEditPerson = false;
    this.editingPerson = null;
    this.editPersonName = '';
    this.editPersonRelationship = RelationshipType.OTHER;
  }

  /**
   * 添加人物
   */
  private addPerson() {
    this.addPersonName = '';
    this.addPersonRelationship = RelationshipType.OTHER;
    this.showAddPerson = true;
  }

  /**
   * 保存添加的人物
   */
  private async saveAddPerson() {
    if (!this.addPersonName.trim()) {
      promptAction.showToast({
        message: '请输入姓名',
        duration: 2000
      });
      return;
    }

    try {
      const newPerson: Person = {
        id: '',
        name: this.addPersonName.trim(),
        relationshipType: this.addPersonRelationship,
        relationshipTags: [],
        phone: '',
        avatar: '',
        contactId: '',
        createTime: 0,
        updateTime: 0
      };

      await this.dataService.addPerson(newPerson);
      await this.loadData();
      
      this.showAddPerson = false;
      this.addPersonName = '';
      this.addPersonRelationship = RelationshipType.OTHER;
      
      promptAction.showToast({
        message: '人物添加成功',
        duration: 2000
      });
    } catch (error) {
      console.error('添加人物失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '添加失败，请重试',
        duration: 2000
      });
    }
  }

  /**
   * 取消添加人物
   */
  private cancelAddPerson() {
    this.showAddPerson = false;
    this.addPersonName = '';
    this.addPersonRelationship = RelationshipType.OTHER;
  }

  /**
   * 更新人物信息
   */
  private async updatePerson(personId: string, newName: string, newRelationshipType: RelationshipType) {
    try {
      console.info('更新人物信息:', { personId, newName, newRelationshipType });
      
      // 获取当前人物信息
      const currentPerson = await this.dataService.getPersonById(personId);
      if (!currentPerson) {
        throw new Error('人物不存在');
      }
      
      // 更新数据库
      await this.dataService.updatePerson(personId, {
        id: currentPerson.id,
        name: newName,
        relationshipType: newRelationshipType,
        relationshipTags: currentPerson.relationshipTags,
        phone: currentPerson.phone,
        avatar: currentPerson.avatar,
        contactId: currentPerson.contactId,
        createTime: currentPerson.createTime,
        updateTime: currentPerson.updateTime
      });
      
      // 重新加载数据
      await this.loadData();
      
      console.info('人物信息更新成功');
      promptAction.showToast({
        message: '人物信息更新成功',
        duration: 2000
      });
      
    } catch (error) {
      console.error('更新人物信息失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '更新失败，请重试',
        duration: 2000
      });
    }
  }

  /**
   * 构建编辑人物对话框
   */
  @Builder
  buildEditPersonDialog() {
    Column() {
      Column() {
        // 标题
        Row() {
          Text('编辑人物')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .layoutWeight(1)

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor('#999999')
            .onClick(() => {
              this.cancelEditPerson();
            })
        }
        .width('100%')
        .padding({ bottom: 20 })

        // 姓名输入
        Column() {
          Text('姓名')
            .fontSize(14)
            .fontColor('#ff000000')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          TextInput({ placeholder: '请输入姓名', text: this.editPersonName })
            .fontSize(16)
            .height(48)
            .backgroundColor('#F8F8F8')
            .borderRadius(8)
            .fontColor('#ff000000')
            .fontColor('#000000') // 改为黑色文字
            .placeholderColor('#999999') // 占位文字灰色
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => {
              this.editPersonName = value;
            })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: 20 })

        // 关系选择
        Column() {
          Text('关系类型')
            .fontSize(14)
            .fontColor('#666666')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Scroll() {
            Row() {
              ForEach(this.relationshipConfigs, (config: RelationshipConfig) => {
                Column() {
                  Text(config.icon)
                    .fontSize(24)
                    .margin({ bottom: 4 })
                  
                  Text(config.name)
                    .fontSize(12)
                    .fontColor(this.editPersonRelationship === config.type ? '#FFFFFF' : '#333333')
                }
                .width(60)
                .height(60)
                .backgroundColor(this.editPersonRelationship === config.type ? config.color : '#F8F8F8')
                .borderRadius(8)
                .justifyContent(FlexAlign.Center)
                .margin({ right: 8 })
                .onClick(() => {
                  this.editPersonRelationship = config.type;
                })
              })
            }
            .padding({ left: 4, right: 4 })
          }
          .width('100%')
          .height(80)
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: 30 })

        // 按钮
        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
            .height(48)
            .layoutWeight(1)
            .onClick(() => {
              this.cancelEditPerson();
            })

          Button('保存')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .backgroundColor('#CA3A32')
            .borderRadius(8)
            .height(48)
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => {
              this.saveEditPerson();
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(24)
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .margin({ left: 20, right: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      // 点击背景关闭对话框
      this.cancelEditPerson();
    })
  }

  /**
   * 构建添加人物对话框
   */
  @Builder
  buildAddPersonDialog() {
    Column() {
      Column() {
        // 标题
        Row() {
          Text('添加人物')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .layoutWeight(1)

          Image($r('app.media.ic_back'))
            .width(24)
            .height(24)
            .fillColor('#999999')
            .onClick(() => {
              this.cancelAddPerson();
            })
        }
        .width('100%')
        .padding({ bottom: 20 })

        // 姓名输入
        Column() {
          Text('姓名')
            .fontSize(14)
            .fontColor('#666666')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          TextInput({ placeholder: '请输入姓名', text: this.addPersonName })
            .fontSize(16)
            .height(48)
            .backgroundColor('#F8F8F8')
            .borderRadius(8)
            .fontColor('#000000') // 改为黑色文字
            .placeholderColor('#999999') // 占位文字灰色
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => {
              this.addPersonName = value;
            })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: 20 })

        // 关系选择
        Column() {
          Text('关系类型')
            .fontSize(14)
            .fontColor('#666666')
            .alignSelf(ItemAlign.Start)
            .margin({ bottom: 8 })

          Scroll() {
            Row() {
              ForEach(this.relationshipConfigs, (config: RelationshipConfig) => {
                Column() {
                  Text(config.icon)
                    .fontSize(24)
                    .margin({ bottom: 4 })
                  
                  Text(config.name)
                    .fontSize(12)
                    .fontColor(this.addPersonRelationship === config.type ? '#FFFFFF' : '#333333')
                }
                .width(60)
                .height(60)
                .backgroundColor(this.addPersonRelationship === config.type ? config.color : '#F8F8F8')
                .borderRadius(8)
                .justifyContent(FlexAlign.Center)
                .margin({ right: 8 })
                .onClick(() => {
                  this.addPersonRelationship = config.type;
                })
              })
            }
            .padding({ left: 4, right: 4 })
          }
          .width('100%')
          .height(80)
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: 30 })

        // 按钮
        Row() {
          Button('取消')
            .fontSize(16)
            .fontColor('#666666')
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
            .height(48)
            .layoutWeight(1)
            .onClick(() => {
              this.cancelAddPerson();
            })

          Button('添加')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .backgroundColor('#CA3A32')
            .borderRadius(8)
            .height(48)
            .layoutWeight(1)
            .margin({ left: 12 })
            .onClick(() => {
              this.saveAddPerson();
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(24)
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .margin({ left: 20, right: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('rgba(0, 0, 0, 0.5)')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      // 点击背景关闭对话框
      this.cancelAddPerson();
    })
  }

}
