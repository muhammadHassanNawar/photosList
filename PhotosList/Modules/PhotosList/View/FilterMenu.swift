//
//  FilterMenu.swift
//  PhotosList
//

import UIKit

/// The filters as a menu, with one choice for each and a way to reset them all.
@MainActor
enum FilterMenu {
    static func make(for filters: PhotoFilters, onChange: @escaping (PhotoFilters) -> Void) -> UIMenu {
        func submenu<Value: CaseIterable & Equatable>(
            _ title: String, _ keyPath: WritableKeyPath<PhotoFilters, Value>, name: (Value) -> String
        ) -> UIMenu {
            let actions = Value.allCases.map { value in
                UIAction(title: name(value), state: filters[keyPath: keyPath] == value ? .on : .off) { _ in
                    var changed = filters
                    changed[keyPath: keyPath] = value
                    onChange(changed)
                }
            }
            let menu = UIMenu(title: title, options: .singleSelection, children: actions)
            menu.subtitle = name(filters[keyPath: keyPath])
            return menu
        }

        let reset = UIAction(title: Texts.resetFilters,
                             image: UIImage(systemName: "arrow.counterclockwise"),
                             attributes: filters.isActive ? .destructive : .disabled) { _ in onChange(PhotoFilters()) }
        return UIMenu(title: Texts.filters, children: [
            submenu(Texts.license, \.license, name: \.name),
            submenu(Texts.orientation, \.orientation, name: \.name),
            submenu(Texts.size, \.size, name: \.name),
            UIMenu(options: .displayInline, children: [reset])
        ])
    }
}
