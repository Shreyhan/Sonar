//
//  StatPanelView.swift
//  SpotifyGuessr
//
//  Created by Shreyhan Lakhina on 4/15/26.
//

import SwiftUI

struct StatPanelView<Num: Numeric>: View {
    let image: String
    let stat: String
    let value: Num
    var formattedValue: String {
        if let value = value as? Double {
            return String(format: "%.2f", value)
        } else if let value = value as? Float {
            return String(format: "%.2f", value)
        } else {
            return "\(value)"
        }
    }
    
    var body: some View {
        VStack {
            HStack {
                VStack(alignment: .center) {
                    Image(systemName: image)
                        .foregroundStyle(Color.accentColor)
                        .scaleEffect(1.75)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text(stat)
                    Text(formattedValue)
                        .bold()
                        .font(.title)
                }
            }
        }
        .frame(width: 125, height: 50)
        .padding(20)
        .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 20))
    }
}

#Preview("Int") {
    StatPanelView(image: "gamecontroller.fill", stat: "Games Played", value: 23)
}

#Preview("Double") {
    StatPanelView(image: "hourglass", stat: "Average Time", value: 5.2493)
}
