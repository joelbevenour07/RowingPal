//
//  Item.swift
//  RowingPal_Project
//
//  Created by Joel Bevenour on 2/3/25.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
