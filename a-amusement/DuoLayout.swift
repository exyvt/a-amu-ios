//
//  DuoLayout.swift
//  a-amusement
//

import SwiftUI

enum DeviceLayout {
    static func isDuo(size: CGSize, insets: EdgeInsets) -> Bool {
        if UIDevice.current.userInterfaceIdiom != .phone { return false }
        return insets.trailing >= 60
    }
}

