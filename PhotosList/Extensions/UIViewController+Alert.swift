//
//  UIViewController+Alert.swift
//  PhotosList
//
//  Created by Mohamed Hassan Nawar on 17/05/2022.
//

import UIKit

extension UIViewController {
    func showMessageAlert(_ message: String) {
        // Presenting over another controller would be dropped by UIKit with a console warning.
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: "Dismiss alert"), style: .default))
        present(alert, animated: true)
    }
}
