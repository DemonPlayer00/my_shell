pragma Singleton

import QtQuick
import Caelestia.I18n

QtObject {
    id: root

    readonly property list<var> pages: [
        // Appearance
        {
            label: Tr.tr("壁纸和风格"),
            icon: "palette",
            description: Tr.tr("壁纸、字体、颜色"),
            category: "appearance"
        },

        // Connectivity
        // TODO
        // {
        //     label: Tr.tr("展示"),
        //     icon: "monitor",
        //     description: Tr.tr("Output configuration"),
        //     category: "connectivity"
        // },
        {
            label: Tr.tr("网络"),
            icon: "wifi",
            description: Tr.tr("Wi-Fi、以太网、VPN"),
            category: "connectivity"
        },
        {
            label: Tr.tr("连接设备"),
            icon: "devices_other",
            description: Tr.tr("蓝牙、配对"),
            category: "connectivity",
            noFill: true
        },
        {
            label: Tr.tr("音频"),
            icon: "volume_up",
            description: Tr.tr("应用程序音量、声音设备"),
            category: "connectivity"
        },

        // System
        {
            label: Tr.tr("更新"),
            icon: "update",
            description: Tr.tr("系统更新"),
            category: "system"
        },
        {
            label: Tr.tr("插件"),
            icon: "extension",
            description: Tr.tr("管理插件"),
            category: "system"
        },

        // Shell
        {
            label: Tr.tr("面板"),
            icon: "dock_to_bottom",
            description: Tr.tr("仪表板、任务栏、启动器、侧边栏"),
            category: "shell"
        },
        {
            label: Tr.tr("应用程序"),
            icon: "apps",
            description: Tr.tr("默认应用程序、收藏夹、隐藏应用程序"),
            category: "shell"
        },
        {
            label: Tr.tr("服务"),
            icon: "build",
            description: Tr.tr("投票间隔、歌词后端"),
            category: "shell"
        },
        {
            label: Tr.tr("语言和地区"),
            icon: "globe",
            description: Tr.tr("界面语言、天气位置、显示单位"),
            category: "shell"
        },

        // About
        {
            label: Tr.tr("关于"),
            icon: "info",
            description: Tr.tr("系统信息、学分"),
            category: "about"
        },
    ]
}
