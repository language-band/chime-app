#!/bin/bash

# Chime DMG 创建脚本
# 简单易用的 DMG 打包工具

set -e

echo "🔧 Chime DMG 创建工具"
echo "======================"
echo ""

# 配置
APP_NAME="Chime"
VERSION="1.0.0"
DMG_NAME="${APP_NAME}-${VERSION}-macos.dmg"
APP_PATH="build/macos/Build/Products/Release/${APP_NAME}.app"
OUTPUT_DIR="dist"

# 检查应用程序
if [ ! -d "${APP_PATH}" ]; then
    echo "❌ 错误: 应用程序未找到"
    echo "请先运行: flutter build macos --release"
    exit 1
fi

# 创建输出目录
mkdir -p "${OUTPUT_DIR}"

# 清理旧文件
echo "🧹 清理旧文件..."
rm -rf "${OUTPUT_DIR}/${DMG_NAME}" 2>/dev/null || true

# 创建临时目录
TEMP_DIR="$(mktemp -d)"
echo "📁 创建临时目录: ${TEMP_DIR}"

# 复制应用程序
echo "📦 复制应用程序..."
cp -R "${APP_PATH}" "${TEMP_DIR}/"

# 创建 Applications 链接
echo "🔗 创建 Applications 链接..."
ln -sf /Applications "${TEMP_DIR}/Applications"

# 计算 DMG 大小
APP_SIZE=$(du -sk "${APP_PATH}" | cut -f1)
DMG_SIZE=$((APP_SIZE * 120 / 100 / 1024))  # 增加20%空间并转换为MB
DMG_SIZE=$((DMG_SIZE < 50 ? 50 : DMG_SIZE))  # 最小50MB

echo "📊 应用程序大小: $((APP_SIZE/1024))MB"
echo "📊 DMG 大小: ${DMG_SIZE}MB"

# 创建 DMG
echo "🛠️  创建 DMG..."
hdiutil create \
    -volname "${APP_NAME} ${VERSION}" \
    -srcfolder "${TEMP_DIR}" \
    -ov \
    -format UDZO \
    -imagekey zlib-level=9 \
    -fs HFS+ \
    -size "${DMG_SIZE}m" \
    "${OUTPUT_DIR}/${DMG_NAME}"

# 清理临时目录
echo "🧹 清理临时文件..."
rm -rf "${TEMP_DIR}"

# 验证 DMG
echo "✅ 验证 DMG..."
if hdiutil verify "${OUTPUT_DIR}/${DMG_NAME}" > /dev/null 2>&1; then
    echo "✓ DMG 验证通过"
else
    echo "⚠️  DMG 验证警告（文件已创建）"
fi

# 显示结果
FILE_SIZE=$(du -h "${OUTPUT_DIR}/${DMG_NAME}" | cut -f1)

echo ""
echo "🎉 DMG 创建成功！"
echo "======================"
echo ""
echo "📦 文件: ${OUTPUT_DIR}/${DMG_NAME}"
echo "📏 大小: ${FILE_SIZE}"
echo ""
echo "🖥️  系统要求: macOS 10.15+"
echo ""
echo "📋 安装说明:"
echo "   1. 双击打开 ${DMG_NAME}"
echo "   2. 将 ${APP_NAME}.app 拖到 Applications 文件夹"
echo "   3. 在 Applications 中启动 ${APP_NAME}"
echo ""
echo "✅ 完成！"
