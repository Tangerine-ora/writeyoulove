// 文件导出跨平台封装 —— 条件 import 选实现
// Web 用 Blob + <a download> 触发浏览器下载，其它平台写入应用文档目录
export 'file_saver_io.dart' if (dart.library.html) 'file_saver_web.dart';
