//
//  UITableView+Reusable.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import UIKit

extension UITableViewCell {
    static var reuseIdentifier: String { String(describing: self) }
}

extension UITableView {
    /// Registers a cell whose nib and reuse identifier are both named after its class.
    func register<Cell: UITableViewCell>(_ cellType: Cell.Type) {
        let nib = UINib(nibName: cellType.reuseIdentifier, bundle: Bundle(for: cellType))
        register(nib, forCellReuseIdentifier: cellType.reuseIdentifier)
    }

    func dequeueReusableCell<Cell: UITableViewCell>(for indexPath: IndexPath) -> Cell {
        guard let cell = dequeueReusableCell(withIdentifier: Cell.reuseIdentifier, for: indexPath) as? Cell else {
            fatalError("\(Cell.self) must be registered with the reuse identifier \(Cell.reuseIdentifier)")
        }
        return cell
    }
}
