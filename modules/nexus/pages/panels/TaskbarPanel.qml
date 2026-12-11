pragma ComponentBehavior: Bound

import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("任务栏")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Behaviour
        SectionHeader {
            first: true
            text: Tr.tr("行为")
        }

        ToggleRow {
            first: true
            text: Tr.tr("执着的")
            subtext: Tr.tr("始终保持状态栏可见")
            checked: Config.bar.persistent
            onToggled: GlobalConfig.bar.persistent = checked
        }

        ToggleRow {
            text: Tr.tr("悬停时显示")
            subtext: Tr.tr("当光标到达屏幕边缘时显示状态栏")
            checked: Config.bar.showOnHover
            onToggled: GlobalConfig.bar.showOnHover = checked
        }

        StepperRow {
            last: true
            label: Tr.tr("阻力阈值")
            subtext: Tr.tr("触发状态栏显示前需拖动的像素")
            value: Config.bar.dragThreshold
            from: 0
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.bar.dragThreshold = v
        }

        // Components
        SectionHeader {
            text: Tr.tr("成分")
        }

        NavRow {
            first: true
            icon: "workspaces"
            text: Tr.tr("工作区")
            subtext: Tr.tr("指示器、窗口图标")
            onClicked: root.nState.openSubPage(6)
        }

        NavRow {
            icon: "web_asset"
            text: Tr.tr("活动窗口")
            subtext: Tr.tr("标题显示、弹出")
            onClicked: root.nState.openSubPage(7)
        }

        NavRow {
            icon: "widgets"
            text: Tr.tr("托盘")
            subtext: Tr.tr("系统托盘图标")
            onClicked: root.nState.openSubPage(8)
        }

        NavRow {
            icon: "signal_cellular_alt"
            text: Tr.tr("状态图标")
            subtext: Tr.tr("看得见的指标")
            onClicked: root.nState.openSubPage(9)
        }

        NavRow {
            last: true
            icon: "schedule"
            text: Tr.tr("时钟")
            subtext: Tr.tr("日期、图标、背景")
            onClicked: root.nState.openSubPage(10)
        }

        // Scroll actions
        SectionHeader {
            text: Tr.tr("滚动动作")
        }

        ToggleRow {
            first: true
            text: Tr.tr("工作区")
            subtext: Tr.tr("滚动工作区指示器以切换工作区")
            checked: Config.bar.scrollActions.workspaces
            onToggled: GlobalConfig.bar.scrollActions.workspaces = checked
        }

        ToggleRow {
            text: Tr.tr("音量")
            subtext: Tr.tr("在状态栏上半部分滚动以调节音量")
            checked: Config.bar.scrollActions.volume
            onToggled: GlobalConfig.bar.scrollActions.volume = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("亮度")
            subtext: Tr.tr("在状态栏下半部分滚动以调整亮度")
            checked: Config.bar.scrollActions.brightness
            onToggled: GlobalConfig.bar.scrollActions.brightness = checked
        }
    }
}
