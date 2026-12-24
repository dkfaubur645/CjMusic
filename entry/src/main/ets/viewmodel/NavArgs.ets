/**
 * 页面间导航参数（避免对路由参数做类型断言）。
 */
export class GroupParam {
  type: string = 'album';
  name: string = '';
  key: string = '';

  constructor(type: string, name: string, key: string) {
    this.type = type;
    this.name = name;
    this.key = key;
  }
}

export class NavArgs {
  static group: GroupParam | null = null;
}
