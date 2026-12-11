pragma Singleton

import ".."
import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.utils

Searcher {
    id: root

    function transformSearch(search: string): string {
        return search.slice(`${GlobalConfig.launcher.actionPrefix}variant `.length);
    }

    list: [
        Variant {
            variant: "vibrant"
            icon: "sentiment_very_dissatisfied"
            name: Tr.trCtx("鲜艳", "M3 scheme variant name")
            description: Tr.tr("高色度调色板。主调色板的色度最大。")
        },
        Variant {
            variant: "tonalspot"
            icon: "android"
            name: Tr.trCtx("色调点缀", "M3 scheme variant name")
            description: Tr.tr("Material 主题颜色的默认值。低彩度的柔和调色板。")
        },
        Variant {
            variant: "expressive"
            icon: "compare_arrows"
            name: Tr.trCtx("表现力", "M3 scheme variant name")
            description: Tr.tr("中等色度调色板。为了多样化，主调色板的色调与种子颜色不同。")
        },
        Variant {
            variant: "fidelity"
            icon: "compare"
            name: Tr.trCtx("保真", "M3 scheme variant name")
            description: Tr.tr("与种子颜色一致，即使种子颜色非常明亮（高彩度）。")
        },
        Variant {
            variant: "content"
            icon: "sentiment_calm"
            name: Tr.trCtx("内容", "M3 scheme variant name")
            description: Tr.tr("几乎与保真变体相同。")
        },
        Variant {
            variant: "fruitsalad"
            icon: "nutrition"
            name: Tr.trCtx("Fruit Salad", "M3 scheme variant name")
            description: Tr.tr("活泼的主题——种子颜色的色调不会出现在主题中。")
        },
        Variant {
            variant: "rainbow"
            icon: "looks"
            name: Tr.trCtx("彩虹", "M3 scheme variant name")
            description: Tr.tr("活泼的主题——种子颜色的色调不会出现在主题中。")
        },
        Variant {
            variant: "neutral"
            icon: "contrast"
            name: Tr.trCtx("中性", "M3 scheme variant name")
            description: Tr.tr("接近灰度，有一丝色度。")
        },
        Variant {
            variant: "monochrome"
            icon: "filter_b_and_w"
            name: Tr.trCtx("单色", "M3 scheme variant name")
            description: Tr.tr("所有颜色都是灰度，没有色度。")
        }
    ]
    useFuzzy: GlobalConfig.launcher.useFuzzy.variants

    component Variant: QtObject {
        required property string variant
        required property string icon
        required property string name
        required property string description

        function onClicked(list: AppList): void {
            list.screenState.launcher = false;
            Quickshell.execDetached(["caelestia", "scheme", "set", "-v", variant]);
        }
    }
}
