import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import AccountContext

private final class RincoeSettingsArguments {
    let context: AccountContext
    let updatePhone: (String) -> Void
    let toggleCollectible: (Bool) -> Void
    let updateStars: (String) -> Void
    let toggleFriendVisualBalance: (Bool) -> Void
    
    init(
        context: AccountContext,
        updatePhone: @escaping (String) -> Void,
        toggleCollectible: @escaping (Bool) -> Void,
        updateStars: @escaping (String) -> Void,
        toggleFriendVisualBalance: @escaping (Bool) -> Void
    ) {
        self.context = context
        self.updatePhone = updatePhone
        self.toggleCollectible = toggleCollectible
        self.updateStars = updateStars
        self.toggleFriendVisualBalance = toggleFriendVisualBalance
    }
}

private enum RincoeSettingsSection: Int32 {
    case phone
    case economy
}

private enum RincoeSettingsEntry: ItemListNodeEntry {
    case phoneHeader(PresentationTheme, String)
    case phoneInput(PresentationTheme, String, String)
    case collectibleToggle(PresentationTheme, String, Bool)
    
    case economyHeader(PresentationTheme, String)
    case starsInput(PresentationTheme, String, String)
    case friendBalanceToggle(PresentationTheme, String, Bool)
    case ratingInfo(PresentationTheme, String)
    
    var section: ItemListSectionId {
        switch self {
        case .phoneHeader, .phoneInput, .collectibleToggle:
            return RincoeSettingsSection.phone.rawValue
        case .economyHeader, .starsInput, .friendBalanceToggle, .ratingInfo:
            return RincoeSettingsSection.economy.rawValue
        }
    }
    
    var stableId: Int32 {
        switch self {
        case .phoneHeader: return 0
        case .phoneInput: return 1
        case .collectibleToggle: return 2
        case .economyHeader: return 3
        case .starsInput: return 4
        case .friendBalanceToggle: return 5
        case .ratingInfo: return 6
        }
    }
    
    static func < (lhs: RincoeSettingsEntry, rhs: RincoeSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! RincoeSettingsArguments
        switch self {
        case let .phoneHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .phoneInput(_, placeholder, value):
            return ItemListSingleLineInputItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: NSAttributedString(string: "РќРѕРјРµСЂ"),
                text: value,
                placeholder: placeholder,
                type: .phone,
                clearType: .always,
                sectionId: self.section,
                textUpdated: { text in
                    arguments.updatePhone(text)
                },
                action: {}
            )
        case let .collectibleToggle(_, title, value):
            return ItemListSwitchItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                value: value,
                sectionId: self.section,
                style: .blocks,
                updated: { val in
                    arguments.toggleCollectible(val)
                }
            )
        case let .economyHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .starsInput(_, placeholder, value):
            return ItemListSingleLineInputItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: NSAttributedString(string: "Stars"),
                text: value,
                placeholder: placeholder,
                type: .number,
                clearType: .always,
                sectionId: self.section,
                textUpdated: { text in
                    arguments.updateStars(text)
                },
                action: {}
            )
        case let .friendBalanceToggle(_, title, value):
            return ItemListSwitchItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                value: value,
                sectionId: self.section,
                style: .blocks,
                updated: { val in
                    arguments.toggleFriendVisualBalance(val)
                }
            )
        case let .ratingInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

public func rincoeSettingsController(context: AccountContext) -> ViewController {
    let arguments = RincoeSettingsArguments(
        context: context,
        updatePhone: { text in
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            RincoeConfig.shared.customPhone = trimmed.isEmpty ? nil : trimmed
        },
        toggleCollectible: { value in
            RincoeConfig.shared.isCollectiblePhone = value
        },
        updateStars: { text in
            RincoeConfig.shared.visualStarsBalance = Int64(text) ?? 0
        },
        toggleFriendVisualBalance: { value in
            RincoeConfig.shared.useVisualBalanceForFriendGifts = value
        }
    )
    
    let signal = combineLatest(
        queue: .mainQueue(),
        context.sharedContext.presentationData,
        RincoeConfig.shared.stateUpdated.get()
    )
    |> map { presentationData, _ -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let config = RincoeConfig.shared
        let entries: [RincoeSettingsEntry] = [
            .phoneHeader(presentationData.theme, "Р’РР—РЈРђР›Р¬РќР«Р™ РќРћРњР•Р "),
            .phoneInput(presentationData.theme, "+888 0000 0000", config.customPhone ?? ""),
            .collectibleToggle(presentationData.theme, "РљРѕР»Р»РµРєС†РёРѕРЅРЅС‹Р№ РЅРѕРјРµСЂ (+888)", config.isCollectiblePhone),
            
            .economyHeader(presentationData.theme, "Р‘РђР›РђРќРЎ, РџРћР”РђР РљР Р Р Р•Р™РўРРќР“"),
            .starsInput(presentationData.theme, "10000", String(config.visualStarsBalance)),
            .friendBalanceToggle(presentationData.theme, "Р’РёР·СѓР°Р»СЊРЅС‹Р№ Р±Р°Р»Р°РЅСЃ РґР»СЏ РїРѕРґР°СЂРєРѕРІ РґСЂСѓР·СЊСЏРј", config.useVisualBalanceForFriendGifts),
            .ratingInfo(presentationData.theme, "РўРµРєСѓС‰РёР№ РІРёР·СѓР°Р»СЊРЅС‹Р№ СѓСЂРѕРІРµРЅСЊ: \(config.visualLevel) РёР· 100 (РћРїС‹С‚: \(config.visualXP) XP)")
        ]
        
        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text("Rincoe Settings"),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back)
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: entries,
            style: .blocks
        )
        return (controllerState, (listState, arguments))
    }
    
    return ItemListController(context: context, state: signal)
}