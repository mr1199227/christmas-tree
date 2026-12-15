# Grand Luxury Tree v17.6.5 · 共享照片圣诞树

在线地址：https://mr1199227.github.io/christmas-tree/

基于 [Hwescon/christmas-tree-v17.6](https://github.com/Hwescon/christmas-tree-v17.6) 的单文件 Three.js + MediaPipe 手势圣诞树，
改成用 Supabase 共享存储：所有访客看到同一棵树，上传的照片、背景音乐和祝福语会保存并实时同步。

- `index.html`：整个页面（Supabase URL 与 publishable key 写在顶部常量里）
- `schema.sql`：Supabase 数据库结构（照片表、设置表、`tree` 存储桶、RLS 规则、实时同步）

操作：空格聚合 / Z 散开 / X 抓照片 / 方向键或拖动旋转；手机单指旋转、双指缩放；允许摄像头可用手势。
限制：最多 300 张照片，音乐仅 mp3 且 ≤10MB。任何打开网址的人都能增删照片、改音乐和祝福语。
